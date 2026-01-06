# RunPod ComfyUI Worker Generator

Claude Code Plugin for generating RunPod Serverless Workers from ComfyUI workflows.

## Features

- **Workflow Analysis**: Automatically detect models, custom nodes from ComfyUI API JSON
- **Project Generation**: Create complete Docker-based RunPod Worker projects
- **n8n Integration**: Templates for n8n workflow integration

## Installation

### Via Claude Code Marketplace

```bash
claude plugins install runpod-comfyui-worker
```

### Manual Installation

1. Clone this repository to your plugins directory:
```bash
git clone https://github.com/xicon/runpod-comfyui-worker-generator ~/.claude/plugins/runpod-comfyui-worker
```

2. Restart Claude Code

## Usage

### Slash Command

```
/generate-worker [workflow_json_path] [project_name]
```

Example:
```
/generate-worker ./my_workflow_api.json my-image-generator
```

### Skill

When discussing ComfyUI or RunPod workers, the skill will automatically assist with:
- Analyzing workflow JSON files
- Generating Dockerfile and handler code
- Providing deployment guidance

## Generated Project Structure

```
my-project/
├── Dockerfile           # Docker image definition with model downloads
├── rp_handler.py        # RunPod Serverless handler
├── requirements.txt     # Python dependencies
├── test_input.json      # Test workflow input
├── test_api.py          # API test script
├── build.ps1            # Windows build script
├── build.sh             # Linux/Mac build script
├── .dockerignore        # Docker build optimization
├── .gitignore           # Git configuration
└── README.md            # Project documentation
```

## Workflow Analysis

The plugin automatically detects:

### Model Loaders
| Node Type | Model Path |
|-----------|------------|
| CheckpointLoaderSimple | /comfyui/models/checkpoints/ |
| UNETLoader | /comfyui/models/diffusion_models/ |
| VAELoader | /comfyui/models/vae/ |
| CLIPLoader | /comfyui/models/text_encoders/ |
| LoraLoader | /comfyui/models/loras/ |
| ControlNetLoader | /comfyui/models/controlnet/ |

### Custom Nodes
Automatically identifies non-standard nodes and suggests GitHub repositories.

## Model Download URLs

Supported sources:
- **HuggingFace**: `https://huggingface.co/{org}/{repo}/resolve/main/{path}`
- **CivitAI**: `https://civitai.com/api/download/models/{id}?token={token}`
- **Direct URLs**: Any direct download link

## API Response Structure

Generated workers return:
```json
{
  "status": "success",
  "prompt_id": "comfyui-prompt-id",
  "images": [
    {
      "filename": "output_00001_.png",
      "image": "base64_encoded_data...",
      "type": "output"
    }
  ],
  "image_count": 1
}
```

## n8n Integration

Access images in n8n:
```
{{ $json.output.images[0].image }}
```

**Important**: Escape newlines in prompts as `\n` for valid JSON.

## Requirements

- Docker
- Docker Hub account
- RunPod account with API key
- ComfyUI workflow exported as API JSON

## License

MIT License

## Author

XiCON
