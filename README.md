# Zodia

Zodia là ứng dụng mobile theo dõi thói quen theo hướng tối giản và riêng tư.
Mỗi thói quen được biểu diễn như một chòm sao, với tiến trình mỗi ngày hiển thị trên lưới sao theo năm.

## Current Status

- Repo hiện đang ở giai đoạn foundation, mới có Flutter scaffold cơ bản.
- Product spec và implementation plan đã được chốt để bắt đầu implement MVP.
- Trạng thái code hiện tại chưa phản ánh đầy đủ tính năng trong docs.

## Product Goals

- Offline hoàn toàn
- Không tài khoản
- Không tracking dữ liệu người dùng
- Nhanh, đơn giản, dễ dùng
- Giao diện mang cảm giác "bầu trời sao"

## MVP Scope

- Tạo / sửa / xoá thói quen
- Chuyển giữa nhiều thói quen và khôi phục thói quen đã chọn gần nhất
- Check-in theo ngày
- Lưới sao theo năm
- Thống kê streak, tổng hoàn thành, completion rate
- Journal theo ngày
- Reminder local
- Export / import JSON có validate và rollback

## Quickstart

Yêu cầu:

- Flutter SDK phù hợp với `pubspec.yaml`
- Xcode nếu chạy iOS simulator
- Android Studio / Android SDK nếu chạy Android

Lệnh cơ bản:

```bash
fvm flutter pub get
dart run build_runner build --delete-conflicting-outputs
fvm flutter analyze
fvm flutter test
fvm flutter run
```

## Generated Files

- Repo không commit file generated như `*.g.dart`.
- Sau khi pull code mới hoặc sau khi đổi schema / annotation / codegen input, hãy chạy lại:

```bash
dart run build_runner build --delete-conflicting-outputs
```

- Nếu chưa chạy codegen, project có thể analyze hoặc build lỗi do thiếu file generated ở local.

## Working Rules

- Ưu tiên offline-first
- Không thêm dependency hoặc abstraction nếu chưa phục vụ MVP rõ ràng
- UI phải đi theo flow: `UI -> Bloc -> UseCase -> Repository -> Local DB`
