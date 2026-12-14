#!/usr/bin/env python
# -*- coding: utf-8 -*-
"""
WMS 批处理脚本构建器：把 UTF-8 母版转成 cmd 能正确读取的 GBK(cp936) 成品。

为什么需要它？
  Windows 中文版系统的 OEM 代码页是 936(GBK)。cmd.exe 读取 .bat 时按当前
  代码页解码字节，如果 .bat 是 UTF-8 且含中文，cmd 会把多字节序列误判成
  命令分隔符，导致整行被截断（例如 echo 行被拆成 "不是内部或外部命令"）。
  解决办法：.bat 以 GBK 保存，且不要在脚本里写 chcp 65001。

用法：
  python scripts/rebuild-bat.py
"""
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SRC_DIR = os.path.join(ROOT, "scripts")

# 母版名 -> 成品名。成品要么放在工作区根目录，要么留在 scripts/ 目录里。
# 路径写成相对于 ROOT 的相对路径。
TARGETS = [
    ("start-all.utf8.bat", "start-all.bat"),
    ("stop-all.utf8.bat", "stop-all.bat"),
    ("start-frontend.utf8.bat", "scripts/start-frontend.bat"),
]


def lint(text: str, name: str) -> list[str]:
    """Catch the cmd block-parser trap before it reaches the user.

    Inside a parenthesised block, cmd scans for the matching ')'. An echo
    line that contains a raw ')' - e.g. "echo timed out (30s)" - makes cmd
    treat that ')' as the end of the block, so the remaining lines fall out
    of the if/else and a detached else branch runs unconditionally.
    Parens inside blocks must be escaped as ^( and ^).
    """
    problems: list[str] = []
    depth = 0
    for lineno, line in enumerate(text.splitlines(), 1):
        stripped = line.strip()
        if stripped.upper().startswith("REM"):
            continue
        if depth > 0 and stripped.lower().startswith("echo"):
            body = stripped[stripped.lower().index("echo") + 4:]
            body = body.replace("^(", "").replace("^)", "")
            if "(" in body or ")" in body:
                problems.append(
                    f"{name}:{lineno}  echo inside a block has raw parentheses - "
                    f"escape them as ^( and ^)  ->  {stripped}"
                )
        clean = line.replace("^(", "").replace("^)", "")
        depth += clean.count("(") - clean.count(")")
        if depth < 0:
            depth = 0
    return problems


def convert(src_path: str, dst_path: str) -> list[str]:
    with open(src_path, "rb") as f:
        raw = f.read()
    # 母版统一存为 UTF-8（允许 BOM）
    text = raw.decode("utf-8-sig")
    # 统一行尾为 CRLF，避免 cmd 在某些环境下的解析异常
    text = text.replace("\r\n", "\n").replace("\r", "\n").replace("\n", "\r\n")
    # 目标编码 cp936；无法表示的字符（如 emoji）用问号兜底
    data = text.encode("gbk", errors="replace")
    with open(dst_path, "wb") as f:
        f.write(data)
    print(f"  [OK] {os.path.basename(dst_path)}  ({len(data)} bytes, GBK)")
    return lint(text, os.path.basename(src_path))


def main() -> int:
    print("构建 GBK 批处理脚本 ...")
    missing = []
    issues: list[str] = []
    for src_name, dst_name in TARGETS:
        src = os.path.join(SRC_DIR, src_name)
        dst = os.path.join(ROOT, dst_name)
        if not os.path.exists(src):
            missing.append(src_name)
            continue
        issues.extend(convert(src, dst))
    if missing:
        print(f"  [!] 缺少母版: {', '.join(missing)}")
        return 1
    if issues:
        print("  [!] lint 发现问题（会导致 cmd 分支执行错乱）:")
        for it in issues:
            print(f"      {it}")
        return 1
    print("构建完成，lint 通过。")
    return 0


if __name__ == "__main__":
    sys.exit(main())
