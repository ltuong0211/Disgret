# Tài khoản và đồng bộ: kế hoạch

> **For agentic workers:** REQUIRED SUB-SKILL: superpowers:executing-plans. Làm trực tiếp trong phiên này (người dùng: "Làm luôn").

**Goal:** Một tài khoản email dùng chung dữ liệu giữa web và app.
**Architecture:** Trạng thái trên máy vẫn là gốc. `cells` ghi mốc sửa của từng mục; bộ đồng bộ kéo, gộp, đẩy lên Firestore qua REST. Web và app dùng chung luật gộp và chung file ca thử.
**Tech Stack:** React 19/TypeScript/vitest; Flutter/dart:io; Firebase Auth + Firestore (REST), Firebase Emulator để thử.
**Spec:** docs/superpowers/specs/2026-12-16-tai-khoan-dong-bo-design.md

## Global Constraints
- Không thêm thư viện vào hai app. Không commit, push, deploy khi chưa được yêu cầu.
- Tâm trạng không bao giờ rời máy.
- Chữ trên màn hình bằng tiếng Việt, theo giọng sẵn có.

## Review Focus
1. Hai thẻ trình duyệt cùng mở: ngọc trai không bị cộng đôi.
2. Đăng xuất rồi người khác đăng nhập trên cùng máy: không lẫn dữ liệu.
3. Việc xong buổi sáng trên web phải nằm đúng ngày trên app.
4. Sửa trong lúc đang đồng bộ: không mất.
5. Tài khoản bị xoá ở máy khác: máy này không đẩy dữ liệu trở lại.

## Tasks
- [x] **1. Firebase:** tạo Firestore `asia-southeast1`, bật email/mật khẩu, `firestore.rules` (chỉ chủ tài khoản, chỉ trường `cells`), giả lập trong `firebase.json`.
- [x] **2. App: giờ và biểu tượng.** `models.dart`: đọc giờ bằng `DateTime.parse(v).toLocal()`. `options.dart`: `habitIconNames` (tên -> IconData), `iconName(String code)`, `iconCode(String name)`. Web: thêm biểu tượng `clean`.
- [x] **3. Ô dữ liệu.** Web `src/logic/cells.ts`, app `lib/logic/cells.dart`: `flatten(state)`, `touch(journal, state, now)`, `merge(local, remote) -> bool`, `applyCells(state, cells)`, `partOf(path)`, `isCopy(a, b)`, `adoptGuest(journal, remote)`. Ca thử chung `test/sync-cases.json`.
- [x] **4. Web:** `src/logic/cloud.ts` (REST), `src/logic/account.ts` (phiên, đồng bộ, `useAccount`), `src/ui/Account.tsx`, nối vào Cài đặt, màn chào, thanh bên, chữ về quyền riêng tư.
- [x] **5. App:** `lib/logic/cloud.dart`, `lib/logic/account.dart`, `lib/ui/settings/account.dart`, nối tương tự; đồng bộ khi mở lại app và sau khi sửa.
- [x] **6. Thử thật:** web trên trình duyệt và app trên máy ảo, cùng một tài khoản trên Firebase giả lập; thử luật bảo mật, mất mạng, hai máy cùng sửa, đăng xuất, xoá tài khoản.
