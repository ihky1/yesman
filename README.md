# yesman

Ask anything — get a dry **yes/no** with a calibrated probability and a
breakdown of what it is made of. No chat, no prose.

Built on TypeSafe Jev 1.14 (`noul` + `choice`). iOS 17+, SwiftUI.

## Screens

| Ask | Yes | No |
| :---: | :---: | :---: |
| <img src="docs/screenshots/ask.png" width="230" alt="Ask: situation and question input"> | <img src="docs/screenshots/answer-yes.png" width="230" alt="Yes answer with probability and three bars"> | <img src="docs/screenshots/answer-no.png" width="230" alt="No answer with probability and three bars"> |
| A situation and one yes/no question. | A verdict, its probability, and three bars that show what it is made of. | The same breakdown, the other way. |

| Oracle | History | Store |
| :---: | :---: | :---: |
| <img src="docs/screenshots/oracle.png" width="230" alt="Oracle: one phrase with its probability"> | <img src="docs/screenshots/history.png" width="230" alt="History log of answered questions"> | <img src="docs/screenshots/store.png" width="230" alt="Store: one-time unlock"> |
| A magic-8-ball: one phrase from 14 presets. | A flat log of answered sessions, newest first. | One purchase, no subscription. |

## Docs

- Release plan and risks: [ROADMAP.md](ROADMAP.md)
- Model quality check: `python3 eval/probe.py` (see [eval/probe.py](eval/probe.py))
- Full project brief (design + spec input): [BRIEF.md](BRIEF.md)
