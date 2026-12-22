# surveykit — 测绘角度与坐标计算（MoonBit）

用 MoonBit 写的测绘外业常用计算库，零依赖。解决的真实问题：全站仪/导线测量里反复手算的
度分秒换算、方位角、坐标正算、导线闭合差、三角高程和多边形面积，符号和象限一错，
整条导线作废。把这些计算钉死在带校验、带测试的代码里，而不是散落在手簿和表格中。

## 功能

| 函数 | 说明 |
|---|---|
| `dms_to_deg` / `dms_to_deg_signed` | 度分秒 → 十进制度，分/秒 ≥60 返回 `None`（外业记录常见笔误） |
| `deg_to_dms` / `format_dms` | 十进制度 → 度分秒，秒四舍五入到 0.01" 并正确进位 |
| `parse_dms` | 解析 `"123 27 36"`、`"123:27:36"`、`"-0 30 0"`、十进制 |
| `azimuth_deg` / `back_azimuth_deg` | 两点方位角（北起顺时针，[0,360)）与反方位角 |
| `angle_diff_deg` | 最小有符号角差，比较观测值与计算值 |
| `distance` / `forward` | 两点距离；坐标正算（方位角+距离推新点） |
| `horizontal_distance` / `height_difference` | 斜距改平距；三角高程高差（含仪器高/目标高） |
| `traverse_closure` | 导线闭合差：Σdx、Σdy、闭合差、全长、相对精度分母（1:N） |
| `polygon_area` | 鞋带公式多边形面积 |
| `angle_sum_misclosure` | 闭合多边形内角和闭合差 |

约定：坐标 x=东、y=北；方位角北起顺时针；角度单位为度，距离单位为米。

## 运行与测试

需要 MoonBit 工具链（https://www.moonbitlang.cn/download）。

```bash
moon check        # 类型检查
moon test         # 8 组测试：换算/解析/象限/正反算往返/闭合差/面积高程
moon run cmd/main # 可运行演示：一条闭合导线端到端核查
```

演示输出（实测，moon 0.1.20261207）：

```
surveykit demo: closed traverse check
parsed azimuth 123 27 36 = 123d27'36.00"
sum dx = 1.00000000000027 m, sum dy = 2.7000623958883807e-13 m
closure error = 1.00000000000027 m over 399 m (relative precision about 1:398)
forward from (1000, 2000) az 45d dist 141.421356 -> (1099.9999998321969, 2099.999999832197)
100m x 100m parcel area = 10000 m^2
```

## 设计说明

- 零依赖：三角函数与开方自实现（泰勒级数 + 半角公式化简 + 牛顿迭代），
  wasm/js/native 目标行为一致，不依赖平台数学库的精度差异。
- 输入校验优先：分/秒越界、解析失败一律返回 `None`，不静默纠正外业记录错误。
- 精度：内部 Double；正反算往返误差 < 1e-6（测试覆盖）。

## 参赛说明

本项目为 2026 MoonBit 线上开源黑客松（12 月赛季）参赛项目，见 `docs/HACKATHON.md`。
AI 辅助用于代码生成与测试，选题、接口与验收标准由参赛者掌握。

## 许可证

Apache-2.0，见 `LICENSE`。
