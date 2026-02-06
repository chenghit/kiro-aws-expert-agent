# Kiro AWS Expert Agent

English | [简体中文](README.zh-CN.md)

A lightweight, on-demand AWS knowledge agent for Kiro CLI that keeps your main session context clean while providing instant access to comprehensive AWS documentation.

## Why This Exists

### The Problem

When working with Kiro CLI, you have two options for accessing AWS knowledge:

1. **Load AWS Knowledge MCP Server globally** - But this:
   - Consumes tokens in every conversation (even non-AWS projects)
   - Slows down Kiro CLI startup time
   - Pollutes your main session context with AWS documentation
   
2. **Search AWS docs manually** - But this:
   - Breaks your development flow
   - Requires context switching
   - Takes more time

### The Solution

`aws-expert` runs as an **isolated subagent** that:

- ✅ **Zero context pollution** - AWS knowledge stays in subagent context, not your main session
- ✅ **On-demand loading** - Only activates when you need AWS information
- ✅ **Fast main sessions** - Your main Kiro CLI starts instantly without loading MCP servers
- ✅ **Clean separation** - Query AWS while working on Python, Node.js, or any other project

## Perfect For

- **Multi-domain developers** - Working on non-AWS projects but occasionally need AWS info
- **Context-conscious users** - Want to preserve main session tokens for actual work
- **Quick lookups** - Need fast AWS answers without switching contexts
- **Exploratory research** - Investigating AWS services before committing to implementation

## When to Use Alternatives

Use **direct MCP Server integration** instead if:
- Your entire project is AWS-focused
- You need extremely detailed answers with complete code examples in every query
- You're implementing production AWS infrastructure

See [Usage section](#known-limitation-response-summarization) for details.

## Features

- **Comprehensive Knowledge Base**: Access AWS official docs, API references, What's New posts, blogs, Well-Architected guidance, and CDK/CloudFormation examples
- **Zero Configuration**: Uses remote AWS Knowledge MCP Server - no local setup required
- **Isolated Context**: Runs as a subagent to keep your main session clean
- **No Authorization Prompts**: Pre-configured for seamless read-only operations
- **Always Up-to-Date**: Real-time access to the latest AWS information

## Prerequisites

- [Kiro CLI](https://kiro.dev/downloads) version 1.24 or higher
- Internet connection (to access AWS Knowledge MCP Server)

## Installation

### One-Line Install

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/chenghit/kiro-aws-expert-agent/main/install.sh)
```

### Manual Install

```bash
# Clone the repository
git clone https://github.com/chenghit/kiro-aws-expert-agent.git
cd kiro-aws-expert-agent

# Run install script
bash install.sh
```

### Update

Simply run the install script again - it will automatically detect and update the existing installation:

```bash
bash install.sh
```

## Usage

In your Kiro CLI session, reference the agent by name in your request:

```bash
# English
> Use the aws-expert agent to find the latest Lambda features

# Chinese
> 使用 aws-expert agent 查询 Lambda 的最新功能

# Natural language
> Ask aws-expert how to configure CloudFront Standard Log v2
```

### Example Queries

```bash
# Query latest features
> Use aws-expert to find what are the new EC2 instance types in 2026

# Get configuration guidance
> Ask aws-expert how do I configure VPC endpoints for S3

# Find best practices
> Use the aws-expert agent to explain DynamoDB data modeling best practices

# Search CDK examples
> Have aws-expert show me CDK examples for Lambda with API Gateway

# Check regional availability
> Use aws-expert to check if AWS App Runner is available in eu-west-1
```

### Known Limitation: Response Summarization

⚠️ **Important**: Kiro's default main agent may sometimes summarize subagent responses, which can result in condensed answers without full code examples. This is a built-in behavior of Kiro CLI's default agent and cannot be changed without creating a custom main agent.

**When this happens**, you have two options:

#### Option 1: Use AWS Knowledge MCP Server Directly (Recommended for detailed queries)

For complete, detailed answers with full code examples, configure AWS Knowledge MCP Server in your main session:

1. Add to `~/.kiro/settings/mcp.json`:
```json
{
  "mcpServers": {
    "aws-knowledge": {
      "url": "https://knowledge-mcp.global.api.aws",
      "type": "http"
    }
  }
}
```

2. Restart Kiro CLI and query directly:
```bash
> Search AWS documentation for CloudFront Standard Log v2 SDK configuration with code examples
```

#### Option 2: Create a Custom Main Agent

Create `~/.kiro/agents/default.json` to override the default agent behavior:

```json
{
  "name": "default",
  "description": "Default agent that preserves subagent details",
  "prompt": "When presenting results from subagents, relay their complete response including all code examples and technical details. Do not summarize or condense subagent responses."
}
```

**Recommendation**:
- Use **aws-expert subagent** for quick queries and exploratory research
- Use **direct MCP integration** when you need complete code examples for implementation

## How It Works

1. **Subagent Architecture**: When invoked, `aws-expert` runs as an isolated subagent with its own context
2. **AWS Knowledge MCP Server**: Connects to AWS's remote MCP server at `https://knowledge-mcp.global.api.aws`
3. **Automatic Return**: Results are automatically returned to your main conversation
4. **Context Isolation**: Keeps your main session clean while accessing extensive AWS documentation

## What Gets Searched

The agent has access to:

- AWS Official Documentation
- API References
- What's New Announcements
- AWS Blogs & Builder Center
- Well-Architected Framework
- Troubleshooting Guides
- AWS Amplify Documentation
- CDK Documentation & Examples
- CloudFormation Templates & References

## Security & Privacy

- **Read-Only Operations**: All tools perform only documentation queries
- **No Local Access**: Does not access your filesystem or execute commands
- **No AWS Credentials Required**: Works without AWS account or credentials
- **Rate Limited**: Subject to AWS Knowledge MCP Server rate limits
- **No Training Data**: Your queries are not used for ML model training (per AWS policy)

## Uninstall

```bash
bash uninstall.sh
```

Or manually remove:

```bash
rm ~/.kiro/agents/aws-expert.json
```

## Troubleshooting

### Agent not found

Make sure you've restarted your Kiro CLI session after installation.

### Connection errors

The agent requires internet access to `https://knowledge-mcp.global.api.aws`. Check your network connection and firewall settings.

### Kiro CLI version

This agent requires Kiro CLI 1.24+. Check your version:

```bash
kiro-cli --version
```

## Contributing

Contributions are welcome! Please feel free to submit a Pull Request.

## License

MIT License - see [LICENSE](LICENSE) file for details.

## Acknowledgments

- Built for [Kiro CLI](https://kiro.dev/)
- Powered by [AWS Knowledge MCP Server](https://awslabs.github.io/mcp/servers/aws-knowledge-mcp-server)

## Related Resources

- [Kiro CLI Documentation](https://kiro.dev/docs/cli)
- [Custom Agents Guide](https://kiro.dev/docs/cli/custom-agents)
- [AWS MCP Servers](https://awslabs.github.io/mcp/)
