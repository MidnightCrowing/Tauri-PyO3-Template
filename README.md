# Tauri-PyO3-Template

![Tauri](https://img.shields.io/badge/Tauri-FFC131?style=for-the-badge&logo=tauri&logoColor=black)
![Vite](https://img.shields.io/badge/Vite-646CFF?style=for-the-badge&logo=vite&logoColor=white)
![React](https://img.shields.io/badge/React-20232A?style=for-the-badge&logo=react&logoColor=61DAFB)
![Rust](https://img.shields.io/badge/Rust-000000?style=for-the-badge&logo=rust&logoColor=white)
![Python](https://img.shields.io/badge/Python-3776AB?style=for-the-badge&logo=python&logoColor=white)

This template is designed for building desktop applications using **Tauri**, **React**, and **Python**.

It enables embedding a standalone Python environment within a Tauri application and facilitates interaction between Rust and Python using **PyO3**.

## Tech Stack

- **Frontend**: [React](https://react.dev/), [TypeScript](https://www.typescriptlang.org/), [Vite](https://vitejs.dev/)
- **Backend**: [Tauri v2](https://v2.tauri.app/) (Rust)
- **Python-Rust Interop**: [PyO3](https://github.com/PyO3/pyo3)
- **Python Runtime**: [Python Build Standalone](https://github.com/indygreg/python-build-standalone) (Portable Python environment)

## Prerequisites

Ensure you have the following installed:

- **Node.js** and **Yarn**
- **Rust** (Cargo)
- **PowerShell** (Required for setup scripts on Windows)

## Quick Start

### 1. Install Dependencies

```bash
yarn install
```

### 2. Configure Python Environment

This project provides helper scripts to automatically download a portable Python runtime and configure resources.

**Download Python Runtime**
Run the download script. It will prompt for the version (default: `3.14.2`) and destination (default: `.python`):

```powershell
.\scripts\download_pbs.ps1
```

### 3. Run Application

```bash
yarn tauri dev
```

## Project Structure

- **`src/`**: React frontend code.
- **`src-tauri/`**: Rust backend code.
  - **`src/lib.rs`**: Main Rust logic, handling Python initialization, `PYTHONPATH` configuration, and Python function calls.
  - **`src-python/`**: Directory for Python scripts (Entry point is typically `main.py`).
- **`scripts/`**: Automation scripts.
  - `download_pbs.ps1`: Downloads the standalone Python build.

## Development Guide

### Adding Python Packages

Since this project uses a standalone Python environment, you can use the helper script at the root directory to install third-party packages (e.g., `requests`, `numpy`):

```powershell
# Install a package
.\pip.ps1 install requests

# Install from a requirements file
.\pip.ps1 install -r requirements.txt
```

This script automatically locates the bundled `.python/python.exe` and forwards commands to `pip`.
