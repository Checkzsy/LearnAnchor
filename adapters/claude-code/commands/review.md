---
description: 查看到期复习项或复习指定技能
argument-hint: [要复习的技能]
disable-model-invocation: true
---

使用已安装的 `learn-anchor` 入口处理触发短语：无参数时为「该复习什么」，有参数时为「复习 $ARGUMENTS」。由入口按需读取 references；入口不存在时如实说明未安装，不模拟。
