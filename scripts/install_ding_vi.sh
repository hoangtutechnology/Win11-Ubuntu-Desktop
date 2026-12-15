#!/usr/bin/env bash
# Optional helper by hoangtutech: install Vietnamese translations for Ubuntu Desktop Icons NG (DING).
set -euo pipefail

if [[ "${EUID}" -ne 0 ]]; then
  echo "Run with sudo: sudo bash $0"
  exit 1
fi

python3 - <<'PY'
import pathlib, struct

translations = {
    "": "Content-Type: text/plain; charset=UTF-8\nLanguage: vi\n",
    "New Folder": "Thư mục mới",
    "New Document": "Tài liệu mới",
    "Paste": "Dán",
    "Undo": "Hoàn tác",
    "Redo": "Làm lại",
    "Select All": "Chọn tất cả",
    "Arrange Icons": "Sắp xếp biểu tượng",
    "Arrange By...": "Sắp xếp theo...",
    "Keep Arranged...": "Luôn tự động sắp xếp...",
    "Keep Stacked by type...": "Nhóm theo loại tệp...",
    "Sort Home/Drives/Trash...": "Xếp Thư mục cá nhân/Ổ đĩa/Thùng rác...",
    "Sort by Name": "Sắp xếp theo tên (A → Z)",
    "Sort by Name Descending": "Sắp xếp theo tên (Z → A)",
    "Sort by Modified Time": "Sắp xếp theo ngày sửa đổi",
    "Sort by Type": "Sắp xếp theo loại tệp",
    "Sort by Size": "Sắp xếp theo kích thước",
    "Show Desktop in Files": "Mở Màn hình nền trong Tập tin",
    "Open in Terminal": "Mở trong Terminal",
    "Change Background…": "Đổi hình nền…",
    "Change Background...": "Đổi hình nền...",
    "Desktop Icons Settings": "Cài đặt biểu tượng màn hình nền",
    "Display Settings": "Cài đặt hiển thị",
    "Find Files on Desktop": "Tìm tệp trên màn hình nền",
    "Open": "Mở",
    "Open All...": "Mở tất cả...",
    "Open With Other Application": "Mở bằng ứng dụng khác",
    "Open All With Other Application...": "Mở tất cả bằng ứng dụng khác...",
    "Allow Launching": "Cho phép khởi chạy",
    "Run as a program": "Chạy như chương trình",
    "Cut": "Cắt",
    "Copy": "Sao chép",
    "Rename…": "Đổi tên…",
    "Rename...": "Đổi tên...",
    "Move to Trash": "Chuyển vào Thùng rác",
    "Delete permanently": "Xóa vĩnh viễn",
    "Empty Trash": "Dọn sạch Thùng rác",
    "Properties": "Thuộc tính",
    "Common Properties": "Thuộc tính chung",
    "Show in Files": "Hiển thị trong Tập tin",
    "Show All in Files": "Hiển thị tất cả trong Tập tin",
    "Extract Here": "Giải nén tại đây",
    "Extract To...": "Giải nén tới...",
    "Send to...": "Gửi tới...",
    "Scripts": "Tập lệnh",
    "Eject": "Đẩy ra",
    "Unmount": "Ngắt kết nối",
    "Cancel": "Hủy",
    "OK": "Đồng ý",
    "Select": "Chọn",
    "Home": "Thư mục cá nhân",
    "Trash": "Thùng rác",
}

items = sorted((k.encode("utf-8"), v.encode("utf-8")) for k, v in translations.items())
n = len(items)
header_size = 28
orig_table_offset = header_size
trans_table_offset = orig_table_offset + n * 8
strings_offset = trans_table_offset + n * 8

orig_offsets, trans_offsets = [], []
blob = bytearray()
cur = strings_offset
for k, _ in items:
    orig_offsets.append((len(k), cur))
    blob.extend(k + b"\x00")
    cur += len(k) + 1
for _, v in items:
    trans_offsets.append((len(v), cur))
    blob.extend(v + b"\x00")
    cur += len(v) + 1

mo = bytearray()
mo.extend(struct.pack("<Iiiiiii", 0x950412DE, 0, n, orig_table_offset, trans_table_offset, 0, 0))
for length, off in orig_offsets:
    mo.extend(struct.pack("<ii", length, off))
for length, off in trans_offsets:
    mo.extend(struct.pack("<ii", length, off))
mo.extend(blob)

targets = [pathlib.Path("/usr/share/locale/vi/LC_MESSAGES/ding.mo")]
ext_dir = pathlib.Path("/usr/share/gnome-shell/extensions/ding@rastersoft.com")
if ext_dir.exists():
    targets.append(ext_dir / "locale/vi/LC_MESSAGES/ding.mo")
for t in targets:
    t.parent.mkdir(parents=True, exist_ok=True)
    t.write_bytes(mo)
    print(f"Installed {t}")
PY
