# Codefriar's Claude Code Plugins

A curated collection of Claude Code plugins for requirements gathering, specification, and development workflow.

## Plugins

### deep-interview

Socratic deep interview with mathematical ambiguity gating. A rigorous alternative to `superpowers:brainstorming` for when ideas are genuinely vague or the stakes are high enough to warrant mathematical clarity tracking.

**Features:**
- One question at a time, always targeting the weakest clarity dimension
- Mathematical ambiguity scoring after every answer (Goal, Constraints, Success Criteria, Context)
- Challenge agents at round thresholds (Contrarian, Simplifier, Ontologist)
- Ontology extraction and stability tracking across rounds
- Rich spec output with clarity breakdown, entity model, and full transcript
- Hands off to `superpowers:writing-plans` when clarity threshold is met

**Requires:** [Superpowers](https://github.com/obra/superpowers) plugin for downstream handoff to `writing-plans` and `subagent-driven-development`.

## Installation

### Add the marketplace

```
/plugin marketplace add YOUR_GITHUB_USERNAME/kevin-claude-plugins
```

### Install a plugin

```
/plugin install deep-interview@kevin-claude-plugins
```

### Direct install (without marketplace)

You can also install plugins directly from this repo:

```
/plugin install https://github.com/YOUR_GITHUB_USERNAME/kevin-claude-plugins
```

## Usage

Once installed, you can invoke the deep interview with:

```
/deep-interview I want to build some kind of task management system but I'm not sure what exactly
```

Or just describe a vague idea in conversation — the skill triggers automatically on phrases like "deep interview", "interview me", "I have a vague idea", "don't assume", or "ask me everything".

## Adding More Plugins

To add a new plugin to this marketplace:

1. Create a directory under `plugins/` with your plugin name
2. Add `.claude-plugin/plugin.json` manifest
3. Add `skills/`, `commands/`, `agents/`, or `hooks/` as needed
4. Add an entry to `.claude-plugin/marketplace.json`
5. Push to GitHub

## License

MIT
