# Kiro AWS Expert Agent

[简体中文](README.md)

A single JSON file that gives Kiro CLI on-demand access to official AWS documentation — without polluting your main session context or slowing down startup.

This post shares the design thinking behind this lightweight approach, and some architectural considerations when working within Kiro CLI's agent system.

## The Problem

I use Kiro CLI daily across various projects, and occasionally need to look up AWS documentation — an API's parameters, a service's regional availability, CDK syntax.

Two options come to mind:

1. **Load [AWS Knowledge MCP Server](https://awslabs.github.io/mcp/servers/aws-knowledge-mcp-server) globally**: Configure it in `~/.kiro/settings/mcp.json` so it loads every time Kiro CLI starts. But that means even when I'm working on a pure frontend project, AWS tool definitions occupy the context window and consume tokens.
2. **Have Kiro search online with web_search**: Kiro CLI has a built-in `web_search` tool. Explicitly asking it to search AWS docs usually gets the job done.

Both work, but neither is ideal.

## Comparing Three Approaches

Before building anything, I carefully compared three approaches:

### Approach 1: Global MCP Server Integration

```json
// ~/.kiro/settings/mcp.json
{
  "mcpServers": {
    "aws-knowledge": {
      "url": "https://knowledge-mcp.global.api.aws",
      "type": "http"
    }
  }
}
```

The best experience — Kiro can directly call specialized tools like `search_documentation`, `read_documentation`, and `get_regional_availability`, returning precise, structured results.

The downside is it's **always on**. MCP server tool definitions appear in every conversation's context, regardless of whether you're doing AWS-related work. For occasional AWS lookups, that's unnecessary overhead.

### Approach 2: web_search

```
> Search AWS docs for how to configure CloudFront Standard Log v2
```

Kiro CLI's built-in `web_search` tool can search the internet, including AWS documentation. No extra configuration needed.

But `web_search` is a general-purpose search engine. Compared to AWS Knowledge MCP Server's specialized tools, the gap is clear:

| | web_search | AWS Knowledge MCP Server |
|---|-----------|--------------------------|
| Data source | General search engine index | AWS official docs, API references, What's New, blogs, Well-Architected, and other structured content |
| Tools | Search + fetch web pages | 5 specialized tools: doc search, doc reading, content recommendations, region listing, regional availability queries |
| Accuracy | May return outdated content or third-party articles | Queries AWS official sources directly |
| Structured queries | Not supported | Supports precise queries by region and service |
| Context consumption | Search results enter main session context | Also enters main session context |

The key difference: `web_search` is like Googling AWS docs, while Knowledge MCP Server is like searching directly within the AWS documentation site. The latter can do things the former cannot — like querying which regions a specific API is available in.

And both share a common problem: **search results enter the main session context**.

### Approach 3: Subagent

This is the approach I chose. Using Kiro CLI's [custom agent](https://kiro.dev/docs/cli/custom-agents/) mechanism, I wrapped AWS Knowledge MCP Server into a standalone subagent.

```
> What are the latest Lambda features?
```

Kiro's default agent reads the subagent's `description`, recognizes this as an AWS-related query, and automatically delegates the request to the `aws-expert` subagent. The subagent calls the MCP server within its own context, queries the documentation, and returns the results to the main session.

The core advantage: **context isolation**. The documentation search process, intermediate results, and tool calls all stay in the subagent's context. The main session only receives the final answer. Neither of the previous approaches can do this.

## The AWS MCP Server Ecosystem

Before choosing which MCP server to use, it's worth knowing what AWS officially provides. The full list is at [awslabs.github.io/mcp](https://awslabs.github.io/mcp/).

The "starter trio" includes:

- **[AWS MCP](https://docs.aws.amazon.com/aws-mcp/latest/userguide/what-is-mcp-server.html)**: Unified entry point, aggregating capabilities from multiple AWS MCP servers
- **[AWS API MCP Server](https://awslabs.github.io/mcp/servers/aws-api-mcp-server)**: Direct AWS API calls
- **[AWS Knowledge MCP Server](https://awslabs.github.io/mcp/servers/aws-knowledge-mcp-server)**: Documentation and knowledge base queries

I chose Knowledge MCP Server because it's entirely read-only documentation queries — no AWS credentials needed, no impact on your account whatsoever. Perfect for wrapping into a safe subagent.

It provides 5 tools:

| Tool | Purpose |
|------|---------|
| `search_documentation` | Search AWS docs with optional topic filtering |
| `read_documentation` | Retrieve doc pages and convert to Markdown |
| `recommend` | Get related content recommendations |
| `list_regions` | List all AWS regions |
| `get_regional_availability` | Query service/API regional availability |

Data sources cover AWS official docs, API references, What's New, Builder Center, blogs, Well-Architected guidance, Amplify docs, and CDK/CloudFormation docs and examples.

## Anatomy of agent.json

The entire subagent is just one JSON file, installed to `~/.kiro/agents/aws-expert.json`:

```json
{
  "name": "aws-expert",
  "description": "Delegate to this agent when the user asks about AWS services, features, configurations, best practices, or troubleshooting. This agent connects to the live AWS Knowledge MCP Server to search real-time official documentation, API references, What's New announcements, blogs, Well-Architected guidance, CDK/CloudFormation examples, and Amplify docs. Use this agent instead of answering from general knowledge whenever the user needs current, accurate, or detailed AWS information. Triggers on: AWS, Lambda, EC2, S3, CloudFront, DynamoDB, ECS, EKS, IAM, VPC, CDK, CloudFormation, Bedrock, SageMaker, or any AWS service name.",
  "prompt": "You are an AWS documentation expert...",
  "mcpServers": {
    "aws-knowledge": {
      "url": "https://knowledge-mcp.global.api.aws",
      "type": "http"
    }
  },
  "tools": ["@aws-knowledge"],
  "allowedTools": ["@aws-knowledge/*"],
  "includeMcpJson": false
}
```

Every field has a specific design rationale:

### description: Routing Instructions for the Main Agent

This is the most critical field. Kiro's default agent (`kiro_default`) uses the `description` to decide whether to delegate a request to this subagent.

If the description simply says "AWS documentation expert", kiro_default might think "I know AWS too" and answer from its own knowledge. So the description must clearly convey two things:

1. **When to delegate**: "Delegate to this agent when..."
2. **Why delegate instead of answering directly**: "This agent connects to the live AWS Knowledge MCP Server" — emphasizing that this subagent can do something kiro_default cannot (query real-time documentation)

The trigger keyword list at the end helps with routing, covering common AWS service names.

### prompt: Behavioral Guidance for the Subagent Itself

`prompt` and `description` serve completely different purposes:

- `description` → For kiro_default to read, deciding "should I invoke this agent?"
- `prompt` → For aws-expert itself to read, deciding "how should I respond once invoked?"

There's a key design consideration here: the subagent's response isn't presented directly to the user. It first goes back to kiro_default, which relays it. During this relay, kiro_default will summarize and compress the content based on its own judgment. If the subagent returns a large block of unstructured text, critical information easily gets lost after compression.

That's why the prompt requires aws-expert to return responses in a fixed structure — Direct Answer, Complete Code Examples, Step-by-Step Instructions, Key Requirements, Documentation URLs. Even if kiro_default compresses the response, the structured format helps it preserve the core content of each section, rather than collapsing the entire response into a sentence or two. The prompt even explicitly states "Your response will be summarized by another agent - make code examples PROMINENT", reminding the subagent to put code examples front and center.

### tools vs allowedTools

These two fields are easy to confuse:

- `tools`: Defines which tools the subagent **can use** (available scope)
- `allowedTools`: Defines which tools can be called **without user confirmation**

Both are essential. Without `tools`, the subagent has no tools available. Without `allowedTools`, every MCP tool call triggers a confirmation prompt.

### includeMcpJson: false

This ensures the subagent doesn't load other MCP servers from the user's global `mcp.json`. aws-expert only needs AWS Knowledge MCP Server — not whatever git, fetch, or other tools the user might have configured. Keeps the subagent's toolset clean.

## Known Limitation: Response Compression

This is the easiest pitfall to hit when using the subagent architecture.

### The Problem

When Kiro's default agent (kiro_default) receives a response from a subagent, it relays the content to the user. During this process, kiro_default will summarize and compress the content based on its own judgment.

### Why This Happens

This isn't a bug — it's kiro_default's design behavior. The subagent's response is just "reference information" to kiro_default, which uses its own judgment to decide how much content to present to the user.

### Workarounds

**Option 1: Structured output in the prompt (already built-in)**

As mentioned above, aws-expert's `prompt` already requires the subagent to return responses in a fixed structure, and explicitly reminds it that "Your response will be summarized by another agent." This is the primary countermeasure — the structured format helps kiro_default preserve the core content of each section during compression, rather than collapsing the entire response into a sentence or two. For most scenarios, this is sufficient.

**Option 2: Explicitly request complete content when asking**

```bash
> Show me complete code examples for CloudFront Functions, relay the subagent's full response without omitting any code
```

Adding phrases like "full response" or "don't omit" can further guide kiro_default to reduce compression. Not guaranteed every time, but improves results in most cases.

**Option 3: Integrate MCP Server directly into the main session**

If your workflow frequently requires complete code examples, the more reliable approach is to skip the subagent and add the MCP Server to your main session:

```json
// ~/.kiro/settings/mcp.json
{
  "mcpServers": {
    "aws-knowledge": {
      "url": "https://knowledge-mcp.global.api.aws",
      "type": "http"
    }
  }
}
```

This way Kiro calls MCP tools directly — results aren't relayed through another agent, so completeness is guaranteed. The trade-off is that MCP tool definitions permanently occupy context.

### How to Choose

- **Quick queries and research** ("What parameters does this API support?" "Which regions is this service available in?") → Use the aws-expert subagent; response compression has minimal impact
- **Need complete code examples for implementation** ("Give me a full CDK stack example") → Direct MCP Server integration is more reliable

## Quick Start

### Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/chenghit/kiro-aws-expert-agent/main/install.sh)
```

Or clone and install locally:

```bash
git clone https://github.com/chenghit/kiro-aws-expert-agent.git
cd kiro-aws-expert-agent
bash install.sh
```

### Usage

Just ask questions directly in Kiro CLI — kiro_default automatically routes to aws-expert based on the question content:

```bash
> What new EC2 instance types were added in 2026?
> How to configure CloudFront Standard Log v2?
> Is AWS App Runner available in eu-west-1?
```

### Uninstall

```bash
rm ~/.kiro/agents/aws-expert.json
```

### Prerequisites

- [Kiro CLI](https://kiro.dev/downloads) 1.24+
- Internet connection

## Conclusion

Looking back, aws-expert itself isn't complex — it's just a JSON file wrapping an MCP server into a subagent. The real value is the thinking behind it: when you find a capability you "occasionally need but don't want always loaded," a subagent is an elegant way to package it.

This pattern isn't limited to AWS documentation queries. Any capability that feels "too heavy for the main session, but inconvenient to go without" can be handled the same way — bind an MCP server, or mount a set of [Skills](https://kiro.dev/docs/cli/custom-agents/configuration-reference/#skill-resources), write a good `description` so kiro_default knows when to delegate, write a good `prompt` to control the subagent's output quality. One JSON file, one specialized tool.

Kiro CLI's [custom agent documentation](https://kiro.dev/docs/cli/custom-agents/) and [configuration reference](https://kiro.dev/docs/cli/custom-agents/configuration-reference/) cover all available fields. If you have your own use case, try starting with a minimal agent.json.

## Related Resources

- [Kiro CLI Custom Agent Documentation](https://kiro.dev/docs/cli/custom-agents)
- [Agent Configuration Reference](https://kiro.dev/docs/cli/custom-agents/configuration-reference/)
- [AWS MCP Servers](https://awslabs.github.io/mcp/)
- [AWS Knowledge MCP Server](https://awslabs.github.io/mcp/servers/aws-knowledge-mcp-server)

## License

MIT License - see [LICENSE](LICENSE) file for details.
