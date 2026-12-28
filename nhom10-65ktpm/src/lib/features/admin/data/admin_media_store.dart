import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../../core/cloud/firebase_services.dart';
import '../../songs/domain/song.dart';

// GIỮ LẠI TỆP NHẠC / ẢNH BÌA MÀ ADMIN CHỌN
// Tệp vừa chọn nằm ở vùng tạm, hệ thống có thể xóa bất cứ lúc nào. Vì vậy phải
// chép vào thư mục riêng của app: <documents>/admin_media/<songId>_<tên tệp>.
// Nếu có bật Firebase Storage thì tải tệp lên và dùng đường dẫn tải về.

class AdminMediaStore {
  AdminMediaStore({this.uploader, Future<Directory> Function()? documentsDir})
    : _documentsDir = documentsDir ?? getApplicationDocumentsDirectory;

  /// null khi chưa bật Storage; lúc đó tệp chỉ nằm trên máy.
  final CloudMediaUploader? uploader;
  final Future<Directory> Function() _documentsDir;

  /// Nhận đường dẫn admin nhập hoặc chọn, trả về đường dẫn để lưu vào bài hát.
  Future<String> persist(String ref, String songId) async {
    // URL và tệp có sẵn trong app thì dùng luôn, không cần chép.
    if (mediaKindOf(ref) != MediaKind.file) return ref;

    final prefix = '${songId}_';
    final name = ref.split(RegExp(r'[\\/]')).last;
    final folder = Directory('${(await _documentsDir()).path}/admin_media');

    // Bước 1: chép vào thư mục của app, trừ khi đã chép từ lần lưu trước.
    final alreadyStored =
        name.startsWith(prefix) &&
        File(ref).parent.path.replaceAll('\\', '/').endsWith('/admin_media');
    var local = ref;
    if (!alreadyStored) {
      await folder.create(recursive: true);
      local = (await File(ref).copy('${folder.path}/$prefix$name')).path;
    }

    // Bước 2: tải lên Storage nếu có bật.
    final cloud = uploader;
    if (cloud == null) return local;
    final remoteName = name.startsWith(prefix) ? name.substring(prefix.length) : name;
    return cloud.upload(local, 'songs/$songId/$remoteName');
  }
}
