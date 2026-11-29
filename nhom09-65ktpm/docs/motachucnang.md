# BÁO CÁO MÔ TẢ CHỨC NĂNG DỰ ÁN BUDDYTALK
## PHÂN HỆ: TRỢ LÝ DỊCH THUẬT TỨC THÌ & SỔ TAY TỪ VỰNG (TRANSLATION ASSISTANT & VOCABULARY NOTEBOOK)

---

## 1. THÔNG TIN CHUNG

- **Học phần:** Phát Triển Ứng Dụng Di Động (PTUDDD)
- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Nhóm thực hiện:** Nhóm 09
- **Đề tài Project cuối kỳ:** **Ứng Dụng Kỷ Luật Cá Nhân Cải Thiện Kỹ Năng Giao Tiếp Và Vượt Rào Cản Ngôn Ngữ (BuddyTalk)**
- **Giảng viên hướng dẫn:** ThS. Đỗ Oanh Cường
- **Thành viên thực hiện phân hệ:**
  - **Họ và tên:** **Trương Tuấn Hải**
  - **Mã sinh viên:** **2351170590**
  - **Vai trò:** Thành viên Nhóm 09
  - **Nhiệm vụ được giao:** Lập trình Phân hệ Trợ lý Dịch thuật tức thì (Translation Assistant) & Sổ tay từ vựng: Tích hợp API Dịch song ngữ đa nền tảng (Trung - Việt - Anh), Trợ lý dịch thuật trực tiếp trong phòng chat và Sổ tay từ vựng cá nhân kết nối Supabase (`vocab_notebook`).

---

## 2. KIẾN TRÚC & CÁC TÍNH NĂNG ĐÃ HOÀN THIỆN

### 2.1. Lõi Dịch Thuật Đa Nền Tảng Trung - Việt - Anh (`chat_online/`)
1. **Chuẩn hóa đa ngôn ngữ (`TranslationLanguage`):** Hỗ trợ 3 ngôn ngữ chính **Tiếng Việt (`vi`) ⇄ Tiếng Anh (`en`) ⇄ Tiếng Trung (`zh-cn`)** và chế độ tự nhận diện (`auto`).
2. **Đa nền tảng Web & Android (`TranslationService`):** Sử dụng gói `translator` (`GoogleTranslator`) chạy thuần HTTP, tương thích 100% trên cả **Flutter Web (Chrome)** và **Android/iOS**.
3. **Bộ nhớ đệm In-memory Cache & Nhận diện thông minh:**
   - Phản hồi tức thì **0ms** với các câu đã từng dịch.
   - Tự động nhận diện ký tự Hán tự và dấu Tiếng Việt (`containsChineseCharacters`, `containsVietnameseDiacritics`) giúp `translateAutoForChat` chọn đúng ngôn ngữ đích.

### 2.2. Phân Hệ Sổ Tay Từ Vựng Cá Nhân (`vocab_notebook/` + Tab `Sổ tay` trên `MainLayout`)
1. **Kết nối trực tuyến Supabase (`public.vocab_notebook`):**
   - `VocabEntryModel`, `VocabFilter`, `VocabRepository`, `VocabProvider` đồng bộ theo tài khoản đăng nhập.
   - Tự động kiểm tra chống trùng từ (`findExistingWord`), hỗ trợ thêm mới, chỉnh sửa, đánh dấu thuộc (`is_mastered`) và xóa từ.
2. **Giao diện Material 3 tông Xanh Ngọc (`VocabNotebookTab`):**
   - **`VocabStatsHeader`:** Thống kê tổng số từ, số từ đang học, số từ đã thuộc và thanh tiến độ `%` thành thạo.
   - **`VocabTranslatorBox`:** Khung tra cứu & dịch nhanh 3 thứ tiếng, đảo chiều ngôn ngữ 1 chạm (`⇄`), sao chép kết quả và lưu thẳng vào Sổ tay.
   - **`VocabFilterBar` & `VocabWordCard`:** Tìm kiếm theo từ/nghĩa/câu ví dụ, lọc theo trạng thái (`Tất cả` / `Đang học` / `Đã thuộc`), lọc theo ngôn ngữ và sắp xếp (`Mới nhất`, `Cũ nhất`, `A → Z`).
   - **`AddVocabDialog`:** Thêm/sửa từ vựng thủ công kèm nút **`Dịch gợi ý`** tự động điền nghĩa.
   - **`VocabFlashcardDialog`:** Chế độ ôn tập **Flashcard lật thẻ 3D 2 mặt** (Mặt trước: Từ vựng + câu ví dụ $\leftrightarrow$ Mặt sau: Nghĩa dịch), cập nhật trạng thái `Đã thuộc` trực tiếp lên Supabase.

### 2.3. Bộ 4 Tính Năng Trợ Lý Trong Phòng Chat (`chat/`)
1. **Dịch nhanh từng tin nhắn & Công tắc Tự động dịch phòng chat:**
   - Bấm icon Dịch cạnh bong bóng chat đối phương để hiện `MessageTranslationFooter` ngay bên dưới tin nhắn.
   - Bật công tắc **`Tự dịch`** trên `ChatRoomHeader` để tự động dịch mọi tin nhắn ngoại ngữ đến; khi nhấn tắt sẽ tự động ẩn toàn bộ bản dịch đang hiển thị (nhưng vẫn giữ Cache).
2. **Tách từ đơn (`Word Chips`) & Lưu từ mới (`MessageWordPickerDialog`):**
   - Chạm **`Tách từ & Lưu`** dưới bản dịch $\rightarrow$ tách câu chat (Anh/Trung) thành từng thẻ từ đơn $\rightarrow$ chạm vào 1 từ mới để tra nghĩa riêng và lưu thẳng vào bảng `vocab_notebook` kèm câu chat gốc làm `example_sentence`.
3. **Dịch hộ khi bí từ & Gửi tin nhắn Song ngữ (`ComposeTranslateDialog`):**
   - Bấm icon Dịch ngay trong `ChatMessageComposer` $\rightarrow$ gõ Tiếng Việt, xem trước bản dịch sang ngôn ngữ đích của phòng $\rightarrow$ chọn **`Thay vào ô chat`** hoặc **`Gửi song ngữ`** (hiển thị câu ngoại ngữ kèm câu Tiếng Việt bên dưới).
4. **Sửa lỗi câu trực tiếp (`InlineCorrectionDialog` & `InlineCorrectionBubble`):**
   - Bấm icon Sửa lỗi cạnh tin nhắn bạn học $\rightarrow$ nhập câu chuẩn và ghi chú giải thích $\rightarrow$ gửi thẻ sửa lỗi trực quan (câu sai bị gạch ngang màu đỏ, câu chuẩn màu xanh lá).

---

## 3. LUỒNG XỬ LÝ TỔNG THỂ

```mermaid
flowchart LR
    Chat["Phòng Chat Realtime (ChatRoomView)"] -->|Dịch nhanh / Tự dịch| Service["TranslationService (VI ⇄ EN ⇄ ZH)"]
    Chat -->|Dịch hộ khi bí từ| Bilingual["Gửi Song ngữ (ComposeTranslateDialog)"]
    Chat -->|Chữa câu sai| Correction["Sửa lỗi trực tiếp (InlineCorrectionBubble)"]
    Service -->|Tách từ Word Chips| Picker["MessageWordPickerDialog"]
    Picker -->|Lưu từ + câu ví dụ| Repo["VocabRepository (Supabase vocab_notebook)"]
    Tab["Tab Sổ tay (VocabNotebookTab)"] <-->|CRUD & Flashcard 3D| Repo
```

---

## 4. KẾT QUẢ KIỂM THỬ TỰ ĐỘNG (UNIT & WIDGET TESTS)

Toàn bộ chức năng đều có bộ kiểm thử tự động chạy bằng `flutter test`:

| STT | Tệp kiểm thử | Phạm vi kiểm thử |
| :-: | :--- | :--- |
| **1** | `test/translation_service_test.dart` | Kiểm thử `TranslationLanguage` (Anh/Việt/Trung/Auto), `TranslationResult` (`toMap`/`fromMap`/`copyWith`), Cache 0ms và nhận diện ký tự Trung/Việt. |
| **2** | `test/vocab_notebook_data_test.dart` | Kiểm thử `VocabEntryModel`, `VocabFilter` (tìm kiếm, lọc ngôn ngữ/trạng thái, sắp xếp) và `VocabProvider` (thêm, chống trùng, `toggleMastered`, xóa). |
| **3** | `test/chat_translate_helper_test.dart` | Kiểm thử `extractWords` (tách từ Anh & Hán tự Trung), mã hóa/giải mã tin nhắn Song ngữ và Inline Correction. |
| **4** | `test/vocab_and_chat_widget_test.dart` | Widget Test giao diện & tương tác của `VocabWordCard`, `InlineCorrectionBubble` và `MessageTranslationFooter`. |
