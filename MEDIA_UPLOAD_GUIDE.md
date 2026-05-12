# Cơ chế đẩy và lấy ảnh/video qua API

## 1. Vấn đề cơ bản

HTTP request thông thường chỉ gửi được text (JSON).
Để gửi file nhị phân (ảnh, video), cần dùng multipart/form-data
— một định dạng đặc biệt chia request thành nhiều phần,
mỗi phần có thể là text hoặc binary.

```
Content-Type: multipart/form-data; boundary=----FormBoundary7MA4YWxk

------FormBoundary7MA4YWxk
Content-Disposition: form-data; name="image"; filename="photo.jpg"
Content-Type: image/jpeg

[bytes nhị phân của file ảnh]
------FormBoundary7MA4YWxk--
```

---

## 2. Tại sao không lưu file trên server của mình?

| Cách | Vấn đề |
|------|--------|
| Lưu trên server (disk) | Server restart mất file, tốn dung lượng, khó scale |
| Lưu trong DB (base64) | Document MongoDB phình to, query chậm |
| Dùng Cloudinary | File lưu trên cloud, CDN nhanh, tự tối ưu, miễn phí đến 25GB |

---

## 3. Luồng ĐẨY ảnh/video lên (Flutter → Cloudinary)

```
User chọn file
      │
      ▼
FilePicker.platform.pickFiles(type: FileType.media)
      │  Mobile: trả về File path
      │  Web: trả về Uint8List (bytes)
      ▼
UploadService.uploadImage(file) / uploadImageBytes(bytes)
      │
      ▼
http.MultipartRequest('POST', uri)
  ..headers['Authorization'] = 'Bearer $token'
  ..files.add(MultipartFile.fromPath('image', filePath))
  // hoặc MultipartFile.fromBytes('image', bytes) cho web
      │  Gửi multipart/form-data đến backend
      ▼
Backend: multer.memoryStorage()
      │  Nhận file vào req.file.buffer (RAM, không ghi disk)
      ▼
uploadToCloudinary(req.file.buffer, 'fourpoint/posts')
      │
      ▼
Readable.from(buffer).pipe(upload_stream)
      │  Stream buffer lên Cloudinary API
      ▼
Cloudinary lưu trữ và tối ưu
      │
      ▼
Trả về result.secure_url
      │  "https://res.cloudinary.com/dvbeooxth/image/upload/v123/fourpoint/posts/abc.jpg"
      ▼
Backend trả về { success: true, url: "https://..." }
      │
      ▼
Flutter lưu URL → gửi vào createPost(imagePath: url)
      │  POST /api/posts  body: { content, imagePath: "https://..." }
      ▼
MongoDB lưu URL (không lưu file)
```

---

## 4. Luồng LẤY ảnh/video về (Cloudinary → Flutter)

```
MongoDB lưu: imagePath = "https://res.cloudinary.com/..."
      │
      ▼
Flutter gọi GET /api/posts
      │
      ▼
Backend trả về JSON có imagePath
      │
      ▼
Flutter nhận URL → Image.network(url) hoặc VideoPlayerWidget(url)
      │
      ▼
Flutter gửi HTTP GET trực tiếp đến Cloudinary CDN
      │  Không qua backend của bạn
      │  Cloudinary tự phục vụ file từ CDN toàn cầu
      ▼
Hiển thị ảnh/video trên màn hình
```

---

## 5. Giải thích từng đoạn code

### Flutter — UploadService (lib/core/services/upload_service.dart)

```dart
static Future<String?> uploadImage(File file) async {
  return _upload(file.path, null, null, '/posts/upload-image');
}
// Dùng cho mobile: có file path thật trên thiết bị

static Future<String?> uploadImageBytes(List<int> bytes, String filename) async {
  return _uploadBytes(bytes, filename, '/posts/upload-image');
}
// Dùng cho web: không có file path, chỉ có bytes trong RAM

static Future<String?> _upload(String filePath, ..., String endpoint) async {
  final token = await ApiClient.getToken();
  // Lấy JWT token để xác thực

  final uri = Uri.parse('${ApiClient.baseUrl}$endpoint');
  final request = http.MultipartRequest('POST', uri)
    ..headers['Authorization'] = 'Bearer $token'
    // Gắn token vào header
    ..files.add(await http.MultipartFile.fromPath(
      'image',      // tên field, phải khớp với upload.single('image') ở backend
      filePath,     // đường dẫn file trên thiết bị
      filename: filePath.split(Platform.pathSeparator).last,
      // Lấy tên file từ path: "/storage/photo.jpg" → "photo.jpg"
    ));

  final res = await request.send().timeout(const Duration(seconds: 120));
  // timeout 120s vì video có thể lớn, upload chậm

  final body = await res.stream.bytesToString();
  // Đọc response stream thành string

  if (res.statusCode == 200 || res.statusCode == 201) {
    return (jsonDecode(body) as Map<String, dynamic>)['url'] as String?;
    // Parse JSON → lấy field 'url'
  }
  return null; // Upload thất bại
}

static Future<String?> _uploadBytes(List<int> bytes, String filename, String endpoint) async {
  final request = http.MultipartRequest('POST', uri)
    ..files.add(http.MultipartFile.fromBytes(
      'image',    // tên field
      bytes,      // dữ liệu nhị phân
      filename: filename,
    ));
  // Tương tự _upload nhưng dùng bytes thay vì file path
}
```

### Backend — upload.middleware.js

```js
const storage = multer.memoryStorage();
// Lưu file vào RAM (Buffer) thay vì ghi xuống disk
// Lý do: nhanh hơn, không cần dọn file tạm sau khi upload xong

const fileFilter = (req, file, cb) => {
  const allowedExt = /\.(jpeg|jpg|png|gif|webp|bmp|mp4|mov|avi|mkv|webm)$/i;
  if (allowedExt.test(file.originalname)) {
    cb(null, true);   // chấp nhận file
  } else {
    cb(new Error('Only image and video files are allowed'), false);
    // Từ chối file không hợp lệ trước khi upload lên Cloudinary
  }
};

const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 50 * 1024 * 1024 }, // 50MB tối đa
});
// Sau khi multer chạy xong:
// req.file.buffer  → bytes của file trong RAM
// req.file.originalname → tên file gốc
// req.file.size → kích thước bytes
// req.file.mimetype → "image/jpeg", "video/mp4"...

const uploadToCloudinary = (buffer, folder = 'fourpoint') => {
  return new Promise((resolve, reject) => {
    const stream = cloudinary.uploader.upload_stream(
      {
        folder,               // thư mục lưu trên Cloudinary: "fourpoint/posts"
        resource_type: 'auto' // tự nhận diện: image, video, raw
        // 'auto' quan trọng: nếu để 'image' thì video sẽ bị lỗi
      },
      (error, result) => {
        if (error) return reject(error);
        resolve(result.secure_url);
        // secure_url: URL HTTPS của file trên Cloudinary CDN
      }
    );

    Readable.from(buffer).pipe(stream);
    // Readable.from(buffer): chuyển Buffer thành Node.js ReadableStream
    // .pipe(stream): đẩy dữ liệu từ ReadableStream vào upload_stream của Cloudinary
    // Giống như nước chảy qua ống: buffer → pipe → Cloudinary
  });
};
```

### Backend — post.routes.js (endpoint upload)

```js
router.post('/upload-image', protect, upload.single('image'), async (req, res) => {
// Thứ tự middleware quan trọng:
// 1. protect: xác thực JWT trước
// 2. upload.single('image'): multer nhận file, lưu vào req.file
// 3. handler: xử lý logic

  if (!req.file) {
    return res.status(400).json({ success: false, message: 'No file uploaded' });
    // Không có file trong request → báo lỗi
  }

  const url = await uploadToCloudinary(req.file.buffer, 'fourpoint/posts');
  // req.file.buffer: bytes của file trong RAM (do multer lưu)
  // 'fourpoint/posts': thư mục trên Cloudinary

  res.json({ success: true, url });
  // Trả về URL cho Flutter
  // Flutter dùng URL này để gửi vào createPost(imagePath: url)
});
```

### Flutter — Hiển thị ảnh (post_card.dart)

```dart
Widget _buildImage(String path) {
  final url = path.startsWith('http')
      ? path                                    // URL Cloudinary → dùng nguyên
      : '${ApiClient.baseUrl.replaceAll('/api', '')}$path';
      // path local → ghép thành full URL (cho ảnh upload cũ trên server)

  if (_isVideoUrl(url)) {
    return VideoPlayerWidget(videoUrl: url);
    // Video: dùng video_player package để stream và phát
  }

  return Image.network(
    url,
    width: double.infinity,
    fit: BoxFit.cover,
    errorBuilder: (_, __, ___) => Container(
      child: Icon(Icons.broken_image),
      // Fallback nếu ảnh không load được (CORS, URL hỏng...)
    ),
  );
  // Image.network: Flutter tự gửi HTTP GET đến Cloudinary CDN
  // Không qua backend của bạn
}

bool _isVideoUrl(String url) {
  final lowerUrl = url.toLowerCase();
  return lowerUrl.endsWith('.mp4') ||
      lowerUrl.endsWith('.mov') ||
      lowerUrl.endsWith('.avi') ||
      lowerUrl.endsWith('.mkv') ||
      lowerUrl.endsWith('.webm') ||
      lowerUrl.contains('/video/');
      // Cloudinary video URL có dạng: .../video/upload/...
}
```

### Flutter — Phát video (video_player_widget.dart)

```dart
_controller = VideoPlayerController.networkUrl(Uri.parse(widget.videoUrl));
// Tạo controller với URL Cloudinary
// video_player package tự xử lý: buffering, streaming, decode

await _controller.initialize();
// Kết nối đến URL, tải metadata (độ phân giải, thời lượng...)
// Chưa tải toàn bộ video, chỉ tải đủ để bắt đầu phát

AspectRatio(
  aspectRatio: _controller.value.aspectRatio,
  // Lấy tỉ lệ khung hình thật của video (16:9, 4:3...)
  child: VideoPlayer(_controller),
  // Widget hiển thị video frame
)

VideoProgressIndicator(
  _controller,
  allowScrubbing: true,
  // Cho phép kéo thanh tiến trình để tua
)
```

---

## 6. Tóm tắt kỹ thuật

### Đẩy lên
- Flutter dùng `http.MultipartRequest` để gửi file dạng `multipart/form-data`
- Backend dùng `multer` nhận file vào RAM (`memoryStorage`)
- Backend dùng `Readable.from(buffer).pipe(upload_stream)` để stream lên Cloudinary
- Cloudinary trả về URL → lưu URL vào MongoDB

### Lấy về
- MongoDB chỉ lưu URL (string), không lưu file
- Flutter nhận URL từ API → gọi thẳng đến Cloudinary CDN
- `Image.network(url)` hoặc `VideoPlayerWidget(url)` tự fetch và hiển thị
- Backend không tham gia vào quá trình lấy file

### Sơ đồ tổng quát

```
[Flutter]          [Backend]          [Cloudinary]       [MongoDB]
    │                  │                   │                  │
    │──multipart──────►│                   │                  │
    │                  │──stream buffer───►│                  │
    │                  │◄──secure_url──────│                  │
    │◄──{ url }────────│                   │                  │
    │                  │                   │                  │
    │──POST /posts─────►│                  │                  │
    │  { imagePath:url }│                  │                  │
    │                  │──────────────────────────────────────►│
    │                  │  Post.create({ imagePath: url })      │
    │                  │                   │                  │
    │──GET /posts──────►│                  │                  │
    │                  │◄─────────────────────────────────────│
    │◄──[{ imagePath }]─│                  │                  │
    │                  │                   │                  │
    │──GET url──────────────────────────►  │                  │
    │◄──[file bytes]────────────────────── │                  │
```
