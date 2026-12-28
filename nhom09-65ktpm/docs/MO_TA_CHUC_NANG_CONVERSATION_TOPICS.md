# BÁO CÁO MÔ TẢ CHỨC NĂNG DỰ ÁN BUDDYTALK
## PHÂN HỆ: GỢI Ý CHỦ ĐỀ, KỊCH BẢN HỘI THOẠI A1–B2 & LUYỆN NHẬP VAI TƯƠNG TÁC (CONVERSATION TOPICS)

---

## 1. THÔNG TIN CHUNG

- **Học phần:** Phát Triển Ứng Dụng Di Động (PTUDDD)
- **Lớp học phần / Lớp sinh hoạt:** 65KTPM
- **Nhóm thực hiện:** Nhóm 09
- **Đề tài:** **Ứng Dụng Kỷ Luật Cá Nhân Cải Thiện Kỹ Năng Giao Tiếp Và Vượt Rào Cản Ngôn Ngữ (BuddyTalk)**
- **Thành viên phụ trách:**
  - **Họ và tên:** **Cao Đức Đạo**
  - **Mã sinh viên:** **2351170581**
  - **Vai trò:** Thành viên Nhóm 09
  - **Phạm vi:** Phân hệ Gợi ý chủ đề & Kịch bản hội thoại tình huống (`conversation_topics`), bao gồm Data Layer, State Management, UI Thư viện A1–B2, UI Chi tiết kịch bản, Gợi ý Chủ đề ngẫu nhiên (Random Icebreaker), Chế độ Luyện Nhập Vai A/B (Interactive Role-Play) và kiểm thử tự động.

---

## 2. MỤC TIÊU NGHIỆP VỤ

Người tự học ngoại ngữ thường rơi vào 2 tình trạng phổ biến:
1. **Bí ý tưởng khi bắt đầu trò chuyện:** Vào phòng chat hoặc gặp bạn học nhưng không biết nói chủ đề gì hay mở lời ra sao.
2. **Đọc kịch bản thụ động, thiếu phản xạ:** Chỉ đọc lướt hội thoại mẫu mà không tự suy nghĩ câu nói tiếng Anh tương ứng với tình huống thực tế.

Phân hệ **Conversation Topics** giải quyết trực diện hai vấn đề này bằng:
- Kho **10 chủ đề thực tế chuẩn khung CEFR (A1, A2, B1, B2)** kèm bộ lọc cấp độ, danh mục và tìm kiếm song ngữ Anh–Việt.
- **Gợi ý câu mở đầu hội thoại (Conversation Starters)** kèm mẹo sử dụng (`tip`) và nút **sao chép nhanh 1 chạm** để dùng ngay trong phòng chat.
- **Gợi ý Chủ đề ngẫu nhiên (Random Icebreaker):** Chọn ngẫu nhiên một chủ đề chưa hoàn thành (tránh lặp lại chủ đề vừa quay) cùng 1 câu mở đầu nổi bật.
- **Chế độ Luyện Nhập Vai Tương Tác A/B (Interactive Role-Play Mode):** Cho phép người học chọn đóng **Vai A** hoặc **Vai B**, chạy hội thoại từng lượt có thanh tiến độ, tự ẩn đáp án tiếng Anh ở lượt của người học (chỉ hiện gợi ý tiếng Việt) để tự luyện nói phản xạ rồi bấm **"Hiện đáp án mẫu"** đối chiếu.
- **Theo dõi & đồng bộ tiến độ hoàn thành** lên bảng `user_topic_progress` trên Supabase Cloud (tự đồng bộ khóa ngoại an toàn và có fallback khi offline).

---

## 3. KIẾN TRÚC & CẤU TRÚC MÃ NGUỒN (FEATURE-FIRST)

Toàn bộ mã nguồn nằm độc lập trong `nhom09-65ktpm/src/lib/features/conversation_topics/` và `test/conversation_topics_test.dart`, **không thay đổi thiết kế Database chung** của nhóm (sử dụng đúng 2 bảng `conversation_topics` và `user_topic_progress` trong `004_topics_sessions.sql`):

```text
nhom09-65ktpm/src/
├── lib/features/conversation_topics/
│   ├── data/
│   │   ├── models/
│   │   │   ├── topic_model.dart                 # TopicModel, ConversationStarter, SampleDialogueLine
│   │   │   └── topic_progress_model.dart        # TopicProgressModel (user_topic_progress)
│   │   ├── seed/
│   │   │   ├── default_topics_beginner.dart     # Chủ đề mẫu sơ cấp A1 - A2
│   │   │   ├── default_topics_intermediate.dart # Chủ đề mẫu trung cấp B1 - B2
│   │   │   └── default_topics_data.dart         # Tổng hợp & lọc nhanh theo cấp độ
│   │   └── repositories/
│   │       └── topics_repository.dart           # Kết nối Supabase, ensureTopicSynced & fallback offline
│   └── presentation/
│       ├── providers/
│       │   └── topics_provider.dart             # Lọc A1-B2, tìm kiếm, pickRandomTopic, Optimistic UI
│       ├── styles/
│       │   └── topics_styles.dart               # Tông Xanh Ngọc (Teal) & badge màu riêng A1-B2
│       ├── components/
│       │   ├── topics_progress_banner.dart      # Banner tổng quan tiến độ hoàn thành (%)
│       │   ├── topics_filter_bar.dart           # Tìm kiếm song ngữ, chip A1-B2, danh mục, chưa xong
│       │   ├── topic_card.dart                  # Thẻ chủ đề hiển thị metadata & nút đánh dấu nhanh
│       │   ├── topics_state_views.dart          # Trạng thái Loading / Empty / ErrorBanner
│       │   ├── random_topic_dialog.dart         # Hộp thoại Gợi ý Chủ đề ngẫu nhiên
│       │   ├── topic_detail_header.dart         # Header chi tiết chủ đề song ngữ
│       │   ├── topic_starter_card.dart          # Thẻ câu mở đầu + mẹo + copy Clipboard
│       │   ├── topic_dialogue_bubble.dart       # Bong bóng lượt thoại A/B + ẩn/hiện dịch
│       │   ├── topic_completion_bar.dart        # Thanh cố định đánh dấu hoàn thành
│       │   └── role_play_turn_card.dart         # Thẻ lượt thoại nhập vai (ẩn đáp án -> hiện đáp án)
│       └── screens/
│           ├── conversation_topics_tab.dart     # Thư viện chủ đề responsive (1-3 cột)
│           ├── topic_detail_screen.dart         # Chi tiết kịch bản & câu mở đầu
│           └── topic_role_play_screen.dart      # Màn hình Luyện Nhập Vai tương tác A/B
└── test/
    └── conversation_topics_test.dart            # Bộ 10 Unit Test & Widget Test tự động
```

---

## 4. LUỒNG TRẢI NGHIỆM NGƯỜI DÙNG (WORKFLOW)

```mermaid
flowchart LR
    A["Tab Chủ đề (ConversationTopicsTab)"] --> B["Lọc A1-B2 / Danh mục / Tìm kiếm"]
    A --> C["Nút Chủ đề ngẫu nhiên (RandomTopicDialog)"]
    B --> D["Chi tiết Chủ đề (TopicDetailScreen)"]
    C -->|"Mở kịch bản"| D
    C -->|"Đổi chủ đề"| C
    D --> E["Sao chép câu mở đầu (Clipboard)"]
    D --> F["Đọc kịch bản A/B (Bật/Tắt dịch)"]
    D --> G["Luyện Nhập Vai A/B (TopicRolePlayScreen)"]
    G --> H["Chọn Vai A/B -> Tự nói theo gợi ý -> Hiện đáp án mẫu"]
    H --> I["Hoàn thành chủ đề -> Đồng bộ Supabase (user_topic_progress)"]
    D --> I
```

---

## 5. KẾT QUẢ KIỂM THỬ & CHẤT LƯỢNG MÃ NGUỒN

- **Phân tích tĩnh (`flutter analyze lib test/conversation_topics_test.dart`):** `No issues found!` (**0 lỗi, 0 cảnh báo**).
- **Kiểm thử tự động (`flutter test test/conversation_topics_test.dart`):** **10/10 test passed**:
  - `TopicModel`: parse JSONB `List<Map>`, `List<String>`, chuỗi JSON, xử lý JSON lỗi an toàn và chuẩn hóa cấp độ.
  - `TopicProgressModel`: đặt `completed_at = null` khi `isCompleted == false`.
  - `DefaultTopicsData`: đảm bảo đủ 4 cấp độ CEFR `A1–B2` kèm câu mở đầu và lượt thoại mẫu.
  - `TopicsProvider`: lọc cấp độ A1–B2, danh mục không phân biệt hoa/thường, tìm kiếm song ngữ, tính bất biến `allTopics`, `pickRandomTopic` tránh lặp, Optimistic UI & revert an toàn khi lỗi mạng.
  - `TopicDetailScreen` (Widget Test): kiểm tra hiển thị câu mở đầu, kịch bản mẫu và công tắc ẩn/hiện bản dịch tiếng Việt.
  - `TopicRolePlayScreen` (Widget Test): kiểm tra ẩn đáp án tiếng Anh ở lượt người học và hiển thị đúng sau khi bấm **"Hiện đáp án mẫu"**.

