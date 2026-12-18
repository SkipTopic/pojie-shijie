# 对话数据格式说明

`data/dialogues/*.json` 每个文件是一段剧情脚本：

```json
{
  "id": "prologue",
  "title": "序章 · 门没锁的那一夜",
  "day": 0,
  "scenes": [
    {
      "id": "场景id",
      "name": "场景名",
      "bg": "背景占位标识",
      "lines": [
        { "speaker": "lin_zhou", "text": "台词", "emote": "normal" },
        { "speaker": "narration", "text": "旁白" },
        { "speaker": "lin_zhou", "text": "内心独白", "think": true },
        { "choice": [
            { "text": "选项文字", "reply": "选择后的回应", "effect": { "flag": "xxx" } }
        ] }
      ]
    }
  ]
}
```

- `speaker`：`data/characters.json` 中的角色 id；`narration` 为旁白；`???` 为未知说话人。
- `think: true`：内心独白（演出时用不同样式）。
- `emote`：`normal / angry / surprised / smile / cold / sad / scared`（可选，供立绘/表情用）。
- `bgm` / `sfx`：可选，填 `assets/audio/` 下的资源 id。
- `effect`：可选，给 Game 状态机用的标记（`flag` / `affinity` / `alert` / `energy`）。
