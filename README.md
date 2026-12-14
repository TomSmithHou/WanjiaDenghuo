# 万家灯火

**[下载 Windows 64 位单文件版（约 124 MB）](https://github.com/TomSmithHou/WanjiaDenghuo/releases/download/v1.2.1/WanjiaDenghuo-1.2.1-Windows-x64.exe)**　｜　[版本说明与 SHA-256 校验值](https://github.com/TomSmithHou/WanjiaDenghuo/releases/tag/v1.2.1)

下载后双击 `WanjiaDenghuo-1.2.1-Windows-x64.exe` 就能玩，无需安装 Godot。

在江畔的五个街坊建楼、挂铃，给十条灯龙各画一条巡游路线。灯龙每到一站，就奏响那里的音。让它们错开半拍，听听同一座城能奏出几种轮唱。

![十条灯龙穿过五坊，桥上与江面同时亮起花火](docs/fireworks.png)

**1.2.1 · 十全十美**　｜　Godot 4.7.2 · GDScript　｜　[实机合奏试听（WAV）](docs/encore.wav)　｜　[玩法手册](docs/play.md)

## 开始一场灯会

1. 进入新城后依次按 **1 → 2 → 3**。经过灯坊、渡口和戏台，办完第一场灯会，金鳞便会沿这三站巡游。
2. 按 **B** 营造楼亭，按 **R** 编排路线。右键点站点可以调音，空格试听，回车保存。
3. 心愿满时回到城里按**空格**放花火，按 **Tab** 赏景。

游戏使用本地存档。Windows 下的工程版和独立版共用 `%APPDATA%\WanjiaDenghuo\LanternTown`。如果已有进度，建议先备份这个目录，避免同时打开两个版本。

## 开发与测试

下载并解压仓库，或用 Git 克隆。用 [Godot 标准版](https://godotengine.org/download/archive/) 导入根目录的 `project.godot`。建议使用 4.7.2，首次导入需要等待字体和音频处理完毕。按 **F5** 启动游戏。

主场景是 [game.tscn](game.tscn)。[town.gd](scripts/town.gd) 负责经营与巡游，[score.gd](scripts/score.gd) 计算乐谱得分，[music.gd](scripts/music.gd) 播放乐音，[city.gd](scripts/city.gd) 绘制街景。音效与字体已经随仓库提供。

在仓库根目录运行以下命令。将 `godot` 换成你电脑上的 Godot 4.7.2 可执行文件路径即可。

```sh
godot --headless --import
godot --headless --script res://checks/music_rules.gd
godot --headless --script res://checks/calibrate.gd
```

第一组测试覆盖合奏、调音、重合判定和跨年继承。第二组用固定随机种子模拟不同的经营策略。两组都不读写玩家存档。更多窗口回放脚本见 [checks](checks/)。

导出 Windows x64 版本时，先在 Godot 安装对应版本的导出模板，再选择「项目 → 导出 → Windows」。请把导出的程序和 [LICENSE](LICENSE)、[notice](notice/) 下的许可文件一起分发。已在 Windows 上测试，其他平台尚未验证。

## 许可

本仓库的原创代码、美术、音频及文档采用 [MIT 许可证](LICENSE)。可以修改、商用和再分发，请保留版权与许可声明。以下第三方内容沿用各自的许可证。

| 内容 | 许可证 |
| --- | --- |
| Ma Shan Zheng 字体 · `art/brush.ttf` | [SIL OFL 1.1](notice/Title-LICENSE.txt) |
| Noto Sans SC 字体 · `art/town.ttf` | [SIL OFL 1.1](notice/OFL.txt) |
| Godot 引擎 | [MIT](notice/Godot-LICENSE.txt) · [引擎及第三方组件声明](https://godotengine.org/license/) |
