# Orca-style Preset cho Workmux

Bộ cấu hình và script giúp dùng [`workmux`](https://github.com/raine/workmux) + `tmux` nhanh và trực quan như **Orca**:
- Vào workspace bằng **1 lệnh `wm`** (tự bật sẵn sidebar bên trái).
- Phím tắt **`Alt+...`** không cần nhớ prefix `Ctrl+b`.
- Dashboard TUI **chia đôi** (`side_by_side`: danh sách + live preview).
- Giao diện `tmux` tông **Catppuccin Mocha** + gợi ý phím tắt ngay ở thanh dưới.
- Tách riêng trong thư mục `orca-preset/`, không sửa code Rust gốc để dễ đồng bộ từ `upstream`.

## Cài đặt nhanh (Linux / macOS)

```bash
chmod +x orca-preset/install.sh
./orca-preset/install.sh
```

Tùy chọn hữu ích:
- `./orca-preset/install.sh --dry-run`: xem trước các file sẽ cài mà không ghi đè.
- `./orca-preset/install.sh --worktree-dir ~/my-worktrees/{project}`: đổi nơi gom worktree.
- `./orca-preset/install.sh --install-dir ~/bin`: đổi thư mục cài binary `workmux` và `wm`.
- `./orca-preset/install.sh --skip-hooks`: bỏ qua bước cài hook theo dõi trạng thái agent.

> Mặc định trên máy có `~/externaldata`, script tự ưu tiên cài binary và gom worktree vào `~/externaldata` (và chỉ tạo symlink ở `~/.local/bin/`) để không tốn dung lượng `/home`.

## Dùng hằng ngày

```bash
cd <đường-dẫn-repo>

# Lần đầu trên repo mới (tùy chọn, hoặc dùng `workmux init`):
cp /path/to/workmux/orca-preset/workmux-repo.yaml.example .workmux.yaml
echo '/.workmux.yaml' >> .git/info/exclude

# Vào workspace tmux (tự bật sidebar trái)
wm

# Tạo worktree + agent + chia pane ngay
wm feat-abc              # dùng agent mặc định (claude)
wm fix-xyz -a codex      # đổi nóng sang codex
wm refactor -l dual      # mở song song claude + codex (50/50)

# Quản lý nhanh
wm open feat-abc         # mở lại worktree cũ
wm rm feat-abc           # xóa worktree + đóng tab
wm dash                  # mở Dashboard TUI (tab worktrees)
wm ls                    # liệt kê worktree
wm sync                  # sync lại .env / symlink cho mọi worktree
```

## Phím tắt trong `tmux` (không cần `Ctrl+b`)

| Phím tắt | Tác dụng |
| --- | --- |
| `Alt+t` | Mở **tab AI/terminal mới** gọn bên trong worktree session hiện tại |
| `Alt+w` | Đóng **tab hiện tại** *(hỏi xác nhận `y/n`)* |
| `Alt+r` | **Đổi tên tab** chat (vd: `api`, `ui`, `review`, `test`) |
| `Alt+s` | Mở **cây worktree + các tab AI** bên trong từng worktree (`choose-tree`) |
| `Alt+b` | Bật/tắt **sidebar trái** (gom nhóm theo từng **worktree**, chung 1 tmux session) |
| `Alt+d` | Mở popup **Dashboard TUI** (chia đôi danh sách + preview) |
| `Alt+n` | Nhập tên nhánh để tạo worktree session mới + agent |
| `Alt+a` | Nhảy về **agent gần nhất** |
| `Alt+←/→/↑/↓` | Chuyển qua lại giữa các pane |
| `Alt+1`..`Alt+9` | Chuyển tab bên trong worktree hiện tại |
| `Ctrl+b` rồi `r` | Reload `~/.tmux.conf` |

*(Vẫn giữ phím tắt cũ `Ctrl+b` + `Ctrl+t` / `Ctrl+s` / `Tab`.)*

## Thành phần trong `orca-preset/`

- [`install.sh`](./install.sh): cài `workmux` (xác minh SHA256), config, `tmux.conf`, `wm` và hooks.
- [`config.yaml`](./config.yaml): cấu hình `~/.config/workmux/config.yaml` (sidebar trái, dashboard `side_by_side`, gom worktree).
- [`tmux.conf`](./tmux.conf): cấu hình `~/.tmux.conf` (Catppuccin Mocha + phím tắt `Alt+...`).
- [`wm`](./wm): wrapper 1 lệnh cho luồng làm việc hằng ngày.
- [`workmux-repo.yaml.example`](./workmux-repo.yaml.example): file `.workmux.yaml` mẫu cho từng repo.

## Đồng bộ bản cập nhật từ `raine/workmux`

```bash
git fetch upstream
git rebase upstream/main
git push --force-with-lease origin main
```
