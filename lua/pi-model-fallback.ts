/**
 * Model Fallback Extension
 *
 * When a model run fails after pi's built-in retries are exhausted, switch to
 * the next model in a configured fallback chain and continue the same request.
 *
 * Chain semantics:
 *   default model -> (pi retries) -> fallback[0] -> (pi retries) -> fallback[1] -> ...
 *
 * The retry count per model comes from pi's own `retry` setting in settings.json:
 *   "retry": { "enabled": true, "maxRetries": 5 }
 *
 * Config (flag wins, then project overrides global):
 * - --fallback-chain-profile <file>   (relative paths resolve against cwd)
 * - <cwd>/.pi/model-fallback.json
 * - ~/.pi/agent/model-fallback.json
 *
 * Example model-fallback.json:
 * {
 *   "enabled": true,
 *   "thinkingLevel": "high",
 *   "fallbacks": ["openai-codex/gpt-5.6-sol", "anthropic/claude-opus-4-7:high"]
 * }
 *
 * Each entry is "provider/model" or "provider/model:<thinking>". Model IDs may
 * contain slashes (e.g. "openrouter/anthropic/claude-sonnet-4"); only the first
 * slash splits the provider from the model. Optional ":<thinking>" (or top-level
 * "thinkingLevel") sets the session thinking level when switching to a fallback.
 *
 * Once a fallback is selected it stays active for the session. Use /model to
 * switch back to the primary.
 */

import { existsSync, readFileSync } from "node:fs";
import { join, resolve } from "node:path";
import type { ExtensionAPI } from "@earendil-works/pi-coding-agent";
import { CONFIG_DIR_NAME, getAgentDir } from "@earendil-works/pi-coding-agent";

type ThinkingLevel = Parameters<ExtensionAPI["setThinkingLevel"]>[0];

const VALID_THINKING_LEVELS = new Set<string>([
	"off",
	"minimal",
	"low",
	"medium",
	"high",
	"xhigh",
	"max",
]);

function isThinkingLevel(value: unknown): value is ThinkingLevel {
	return typeof value === "string" && VALID_THINKING_LEVELS.has(value);
}

interface FallbackConfig {
	enabled?: boolean;
	thinkingLevel?: string;
	fallbacks?: string[];
}

interface FallbackTarget {
	provider: string;
	model: string;
	thinking?: ThinkingLevel;
}

function readConfig(path: string): FallbackConfig | undefined {
	if (!existsSync(path)) return undefined;
	try {
		return JSON.parse(readFileSync(path, "utf-8")) as FallbackConfig;
	} catch (error) {
		console.error(`[model-fallback] Failed to parse ${path}: ${error}`);
		return undefined;
	}
}

/** Flag overrides both files; project-local config overrides the global one. */
function loadConfig(cwd: string, profile: boolean | string | undefined): FallbackConfig {
	if (typeof profile === "string" && profile.length > 0) {
		const profilePath = resolve(cwd, profile);
		const config = readConfig(profilePath);
		if (config) return config;
		console.error(`[model-fallback] Ignoring unreadable --fallback-chain-profile: ${profilePath}`);
	}
	const projectPath = join(cwd, CONFIG_DIR_NAME, "model-fallback.json");
	const globalPath = join(getAgentDir(), "model-fallback.json");
	return readConfig(projectPath) ?? readConfig(globalPath) ?? {};
}

/** Parse "provider/model" or "provider/model:<thinking>"; the provider is the first path segment. */
function parseTarget(entry: string): FallbackTarget | undefined {
	let spec = entry;
	let thinking: ThinkingLevel | undefined;
	const colonIndex = spec.lastIndexOf(":");
	if (colonIndex > 0) {
		const suffix = spec.slice(colonIndex + 1);
		if (isThinkingLevel(suffix)) {
			thinking = suffix;
			spec = spec.slice(0, colonIndex);
		}
	}
	const separator = spec.indexOf("/");
	if (separator <= 0 || separator === spec.length - 1) return undefined;
	return { provider: spec.slice(0, separator), model: spec.slice(separator + 1), thinking };
}

export default function modelFallbackExtension(pi: ExtensionAPI) {
	pi.registerFlag("fallback-chain-profile", {
		description: "Fallback chain config file, overriding <cwd>/.pi/model-fallback.json",
		type: "string",
	});

	pi.on("agent_before_settle", async (event, ctx) => {
		// Only act on runs that ended in a hard error (pi already exhausted its retries).
		if (event.outcome !== "error") return;

		const config = loadConfig(ctx.cwd, pi.getFlag("fallback-chain-profile"));
		if (config.enabled === false) return;

		const entries = config.fallbacks ?? [];
		if (entries.length === 0) return;

		const current = ctx.model;
		if (!current) return;

		// Stop at the first *usable* model after the current one. Models not in the
		// chain (e.g. a manual selection) start the chain from fallbacks[0].
		const currentIndex = entries.findIndex((entry) => {
			const target = parseTarget(entry);
			return target?.provider === current.provider && target.model === current.id;
		});
		let next: typeof current | undefined;
		let nextThinking: ThinkingLevel | undefined;
		for (let i = currentIndex + 1; i < entries.length; i++) {
			const target = parseTarget(entries[i]);
			if (!target) {
				console.error(`[model-fallback] Invalid fallback entry: ${entries[i]}`);
				continue;
			}
			const candidate = ctx.modelRegistry.find(target.provider, target.model);
			if (!candidate) {
				ctx.ui.notify(`[model-fallback] Model not found: ${entries[i]}`, "warning");
				continue;
			}
			if (!(await pi.setModel(candidate))) {
				ctx.ui.notify(`[model-fallback] No auth for ${entries[i]}`, "warning");
				continue;
			}
			nextThinking = target.thinking ?? (isThinkingLevel(config.thinkingLevel) ? config.thinkingLevel : undefined);
			if (nextThinking) {
				pi.setThinkingLevel(nextThinking);
			}
			next = candidate;
			break;
		}
		// Chain exhausted or nothing usable: let the original error surface.
		if (!next) return;

		// Drop the failed assistant turn and hand the request to the next model.
		const drafts = [...event.entries];
		let errorText = "unknown error";
		for (let i = event.context.contextEntries.length - 1; i >= 0; i--) {
			const source = event.context.contextEntries[i].sourceEntry;
			if (source.type !== "message" || source.message.role !== "assistant") continue;
			drafts.push({ type: "context_edit", targetId: source.id, replacement: null });
			if (source.message.errorMessage) errorText = source.message.errorMessage;
			break;
		}
		drafts.push({
			type: "custom_message",
			customType: "model-fallback",
			content: `The previous model (${current.provider}/${current.id}) failed: ${errorText}. Continue and complete the user's request.`,
			display: false,
		});

		const nextLabel = nextThinking ? `${next.provider}/${next.id}:${nextThinking}` : `${next.provider}/${next.id}`;
		ctx.ui.notify(`[model-fallback] ${current.provider}/${current.id} failed -> ${nextLabel}`, "warning");
		return { entries: drafts, continue: true };
	});
}