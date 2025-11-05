# 🧾 PDF Filename Stripper for macOS

## 📘 Overview
The **PDF Filename Stripper** is a Bash script designed for macOS that **monitors a folder for new PDF files**, removes the **last three characters** from each file's name (before `.pdf`), and copies the renamed file to another folder. The **original files remain unchanged**.  

This script is useful for workflows where PDFs arrive periodically, and you need consistent filename formatting automatically.

---

## 🛠 Features

- Monitors a folder in real-time for new PDF files.
- Removes the last three characters from filenames.
- Copies renamed files to a destination folder.
- Prevents duplicate processing of the same file.
- Works on macOS with default Bash (v3.x).
- Logs processed files in a tracking file.

---

## 🔧 Requirements

- macOS
- Bash (default system version)
- [`fswatch`](https://emcrisostomo.github.io/fswatch/) — a macOS-compatible file system watcher.  
  Install via Homebrew:
  ```bash
  brew install fswatch
