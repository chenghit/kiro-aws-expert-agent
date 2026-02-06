# Kiro AWS Expert Agent

[English](README.md) | 简体中文

一个轻量级、按需加载的 AWS 知识查询 agent，为 Kiro CLI 提供独立上下文的 AWS 文档访问能力，保持主会话清洁高效。

## 为什么需要这个工具

### 问题

在使用 Kiro CLI 时，访问 AWS 知识有两种方式：

1. **全局加载 AWS Knowledge MCP Server** - 但这会：
   - 在每次对话中消耗 token（即使是非 AWS 项目）
   - 拖慢 Kiro CLI 启动速度
   - 用 AWS 文档污染主会话上下文
   
2. **手动搜索 AWS 文档** - 但这会：
   - 打断开发流程
   - 需要切换上下文
   - 浪费时间

### 解决方案

`aws-expert` 作为**独立 subagent** 运行：

- ✅ **零上下文污染** - AWS 知识保留在 subagent 上下文中，不影响主会话
- ✅ **按需加载** - 仅在需要 AWS 信息时激活
- ✅ **快速启动** - 主 Kiro CLI 会话无需加载 MCP server，启动迅速
- ✅ **清晰分离** - 在开发 Python、Node.js 等项目时也能随时查询 AWS

## 适用场景

- **多领域开发者** - 主要做非 AWS 项目，但偶尔需要查询 AWS 信息
- **上下文敏感用户** - 希望保留主会话 token 用于实际工作
- **快速查询** - 需要快速获取 AWS 答案而不切换上下文
- **探索性研究** - 在正式实施前调研 AWS 服务

## 何时使用替代方案

如果符合以下情况，建议**直接集成 MCP Server**：
- 整个项目都专注于 AWS
- 每次查询都需要极其详细的答案和完整代码示例
- 正在实施生产环境的 AWS 基础设施

详见[使用说明](#已知限制响应总结)。

## 功能特性

- **全面的知识库**：访问 AWS 官方文档、API 参考、What's New 公告、博客、Well-Architected 指南和 CDK/CloudFormation 示例
- **零配置**：使用远程 AWS Knowledge MCP Server，无需本地设置
- **独立上下文**：作为 subagent 运行，保持主会话清洁
- **无授权提示**：预配置为无缝只读操作
- **始终最新**：实时访问最新的 AWS 信息

## 前置要求

- [Kiro CLI](https://kiro.dev/downloads) 1.24 或更高版本
- 互联网连接（访问 AWS Knowledge MCP Server）

## 安装

### 一键安装

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/chenghit/kiro-aws-expert-agent/main/install.sh)
```

### 手动安装

```bash
# 克隆仓库
git clone https://github.com/chenghit/kiro-aws-expert-agent.git
cd kiro-aws-expert-agent

# 运行安装脚本
bash install.sh
```

### 更新

再次运行安装脚本即可，它会自动检测并更新现有安装：

```bash
bash install.sh
```

## 使用方法

在 Kiro CLI 会话中，通过名称引用 agent：

```bash
# 英文
> Use the aws-expert agent to find the latest Lambda features

# 中文
> 使用 aws-expert agent 查询 Lambda 的最新功能

# 自然语言
> Ask aws-expert how to configure CloudFront Standard Log v2
```

### 查询示例

```bash
# 查询最新功能
> 使用 aws-expert 查询 2026 年新增的 EC2 实例类型

# 获取配置指导
> 让 aws-expert 告诉我如何配置 S3 的 VPC 端点

# 查找最佳实践
> 使用 aws-expert agent 解释 DynamoDB 数据建模最佳实践

# 搜索 CDK 示例
> 让 aws-expert 展示 Lambda 与 API Gateway 的 CDK 示例

# 检查区域可用性
> 使用 aws-expert 检查 AWS App Runner 在 eu-west-1 是否可用
```

### 已知限制：响应总结

⚠️ **重要提示**：Kiro 的默认主 agent 有时会总结 subagent 的响应，这可能导致答案被压缩，缺少完整的代码示例。这是 Kiro CLI 默认 agent 的内置行为，除非创建自定义主 agent，否则无法更改。

**遇到这种情况时**，你有两个选择：

#### 选项 1：直接使用 AWS Knowledge MCP Server（推荐用于详细查询）

如需完整、详细的答案和完整代码示例，在主会话中配置 AWS Knowledge MCP Server：

1. 添加到 `~/.kiro/settings/mcp.json`：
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

2. 重启 Kiro CLI 并直接查询：
```bash
> 搜索 AWS 文档，查找 CloudFront Standard Log v2 的 SDK 配置方法和代码示例
```

#### 选项 2：创建自定义主 Agent

创建 `~/.kiro/agents/default.json` 覆盖默认 agent 行为：

```json
{
  "name": "default",
  "description": "保留 subagent 详细信息的默认 agent",
  "prompt": "在呈现 subagent 的结果时，完整转述其响应，包括所有代码示例和技术细节。不要总结或压缩 subagent 的响应。"
}
```

**建议**：
- 使用 **aws-expert subagent** 进行快速查询和探索性研究
- 使用**直接 MCP 集成**当需要完整代码示例用于实施时

## 工作原理

1. **Subagent 架构**：调用时，`aws-expert` 作为独立 subagent 运行，拥有自己的上下文
2. **AWS Knowledge MCP Server**：连接到 AWS 的远程 MCP server `https://knowledge-mcp.global.api.aws`
3. **自动返回**：结果自动返回到主会话
4. **上下文隔离**：保持主会话清洁，同时访问大量 AWS 文档

## 可查询的内容

Agent 可以访问：

- AWS 官方文档
- API 参考
- What's New 公告
- AWS 博客和 Builder Center
- Well-Architected 框架
- 故障排除指南
- AWS Amplify 文档
- CDK 文档和示例
- CloudFormation 模板和参考

## 安全与隐私

- **只读操作**：所有工具仅执行文档查询
- **无本地访问**：不访问文件系统或执行命令
- **无需 AWS 凭证**：无需 AWS 账户或凭证即可工作
- **速率限制**：受 AWS Knowledge MCP Server 速率限制约束
- **不用于训练**：查询不会用于机器学习模型训练（根据 AWS 政策）

## 卸载

```bash
bash uninstall.sh
```

或手动删除：

```bash
rm ~/.kiro/agents/aws-expert.json
```

## 故障排除

### Agent 未找到

确保安装后重启了 Kiro CLI 会话。

### 连接错误

Agent 需要访问 `https://knowledge-mcp.global.api.aws`。检查网络连接和防火墙设置。

### Kiro CLI 版本

此 agent 需要 Kiro CLI 1.24+。检查版本：

```bash
kiro-cli --version
```

## 贡献

欢迎贡献！请随时提交 Pull Request。

## 许可证

MIT License - 详见 [LICENSE](LICENSE) 文件。

## 致谢

- 为 [Kiro CLI](https://kiro.dev/) 构建
- 由 [AWS Knowledge MCP Server](https://awslabs.github.io/mcp/servers/aws-knowledge-mcp-server) 提供支持

## 相关资源

- [Kiro CLI 文档](https://kiro.dev/docs/cli)
- [自定义 Agent 指南](https://kiro.dev/docs/cli/custom-agents)
- [AWS MCP Servers](https://awslabs.github.io/mcp/)
