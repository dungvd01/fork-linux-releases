# Fork for Linux — Binary Releases

Kho lưu trữ **chỉ chứa bản cài đặt đã đóng gói (Binary Release)** dành cho nội bộ team. Mã nguồn được giữ riêng tại repository phát triển private.

- **Trang tải & xem Changelog trực quan:** [https://dungvd01.github.io/fork-linux-releases/](https://dungvd01.github.io/fork-linux-releases/)
- **Bản phát hành mới nhất:** [Releases](https://github.com/dungvd01/fork-linux-releases/releases/latest)

## Cài đặt nhanh 1 dòng (Ubuntu / Debian x86_64)

### Cài toàn hệ thống (`.deb` chuẩn, khuyên dùng)
```bash
curl -fsSL https://raw.githubusercontent.com/dungvd01/fork-linux-releases/main/install.sh | bash
```

### Cài vào user hiện tại (`~/.local/bin`, không cần `sudo`)
```bash
curl -fsSL https://raw.githubusercontent.com/dungvd01/fork-linux-releases/main/install.sh | bash -s -- --user
```

## Kiểm tra toàn vẹn gói cài

Mỗi bản release đều đính kèm tệp `SHA256SUMS.txt` và đã được kiểm chứng tự động không chứa mã nguồn (`.rs`, `Cargo.toml`).

```bash
sha256sum -c SHA256SUMS.txt
```
