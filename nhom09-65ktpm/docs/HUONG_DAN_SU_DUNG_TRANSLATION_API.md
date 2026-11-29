# Tài Liệu Hướng Dẫn Tích Hợp API Dịch Thuật & Sổ Tay Từ Vựng (BuddyTalk)

- **Học phần:** Phát Triển Ứng Dụng Di Động (PTUDDD) - Lớp 65KTPM
- **Dự án:** BuddyTalk - Ứng dụng kỷ luật cá nhân cải thiện kỹ năng giao tiếp và vượt rào cản ngôn ngữ
- **Phân hệ:** Trợ lý Dịch thuật Tức thì (`chat_online` & `chat`) và Sổ tay Từ vựng (`vocab_notebook`)
- **Người thực hiện:** Trương Tuấn Hải (MSSV: 2351170590)

---

## 1. Tổng quan nâng cấp

Phân hệ Dịch thuật & Sổ tay Từ vựng đã được nâng cấp toàn diện để hoạt động mượt mà trên **cả Flutter Web (`chrome`) lẫn Android**:

1. **Đa nền tảng (Web + Mobile):** Chuyển sang thư viện `translator` (`GoogleTranslator`) chạy thuần HTTP, không phụ thuộc `dart:io`.
2. **Hỗ trợ 3 ngôn ngữ (`TranslationLanguage`):** Tiếng Việt (`vi`) ⇄ Tiếng Anh (`en`) ⇄ Tiếng Trung (`zh-cn`) và chế độ tự động nhận diện (`auto`).
3. **Bộ nhớ đệm In-memory Cache:** Trả về kết quả tức thì (0ms) cho các câu đã dịch trước đó, tránh gọi API lặp lại.
4. **Kết nối Supabase Cloud (`public.vocab_notebook`):** Lưu trữ, lọc, tìm kiếm, đánh dấu thuộc từ và ôn tập Flashcard 3D 2 mặt đồng bộ trực tuyến.
5. **Tích hợp sâu trong Phòng Chat:** Dịch nhanh từng tin nhắn, Công tắc Tự động dịch cả phòng, Tách từ Word Chips lưu từ đơn, Dịch hộ & Gửi song ngữ, Sửa lỗi câu trực tiếp (Inline Correction).

---

## 2. Cấu trúc tệp tin phân hệ

```text
nhom09-65ktpm/src/
├── lib/
│   ├── app/
│   │   ├── buddytalk_app.dart                         # Đăng ký VocabProvider
│   │   └── layouts/main_layout.dart                   # Gắn tab "Sổ tay"
│   └── features/
│       ├── chat_online/
│       │   ├── models/
│       │   │   ├── translation_language.dart          # Enum ngôn ngữ VI / EN / ZH-CN
│       │   │   └── translation_result.dart            # Model kết quả dịch & cache
│       │   └── services/
│       │       └── translation_service.dart           # Singleton Service gọi API
│       ├── vocab_notebook/
│       │   ├── data/
│       │   │   ├── models/vocab_entry_model.dart      # Ánh xạ bảng vocab_notebook
│       │   │   ├── models/vocab_filter.dart           # Lọc & sắp xếp từ vựng
│       │   │   └── repositories/vocab_repository.dart # CRUD Supabase
│       │   └── presentation/
│       │       ├── providers/vocab_provider.dart      # State & thống kê %
│       │       ├── styles/vocab_styles.dart           # Material 3 Teal theme
│       │       ├── components/                        # StatsHeader, TranslatorBox, FilterBar, WordCard, AddDialog, FlashcardDialog
│       │       └── screens/vocab_notebook_tab.dart    # Màn hình Sổ tay chính
│       └── chat/presentation/
│           ├── helpers/chat_translate_helper.dart     # Tách từ & mã hóa Song ngữ / Sửa lỗi
│           └── components/                            # MessageTranslationFooter, MessageWordPickerDialog, ComposeTranslateDialog, InlineCorrectionBubble
└── test/
    ├── translation_service_test.dart
    ├── vocab_notebook_data_test.dart
    ├── chat_translate_helper_test.dart
    └── vocab_and_chat_widget_test.dart
```

---

## 3. Hướng dẫn gọi nhanh `TranslationService` & `VocabProvider`

### 3.1. Gọi dịch song ngữ 3 thứ tiếng
```dart
import 'package:buddytalk/features/chat_online/models/translation_language.dart';
import 'package:buddytalk/features/chat_online/services/translation_service.dart';

final translationService = TranslationService();

// Dịch nhanh Anh -> Việt hoặc Trung -> Việt
final enRes = await translationService.translateEnToVi('Practice makes perfect');
final zhRes = await translationService.translateZhToVi('一起练习口语吧');

// Tự động nhận diện ngôn ngữ trong phòng chat
final autoRes = await translationService.translateAutoForChat(
  'Hôm nay bạn luyện nói thế nào rồi?',
  preferredForeignLang: TranslationLanguage.en,
);
```

### 3.2. Lưu từ mới vào Sổ tay (`vocab_notebook` Supabase)
```dart
import 'package:buddytalk/features/vocab_notebook/presentation/providers/vocab_provider.dart';
import 'package:provider/provider.dart';

final vocabProvider = context.read<VocabProvider>();
await vocabProvider.addOrUpdateWord(
  word: 'fluency',
  translatedMeaning: 'sự trôi chảy',
  sourceLang: 'en',
  targetLang: 'vi',
  exampleSentence: 'Daily discipline builds speaking fluency.',
);
```

---

## 4. Lệnh chạy Kiểm thử (Unit & Widget Tests)

```powershell
cd nhom09-65ktpm/src
flutter analyze
flutter test test/translation_service_test.dart test/vocab_notebook_data_test.dart test/chat_translate_helper_test.dart test/vocab_and_chat_widget_test.dart
```
