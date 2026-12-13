-- Chạy SAU KHI đã tải đủ video lên bucket "clips".
-- Xoá quyền tải lên tạm thời: từ giờ khoá anon chỉ đọc được, không tải lên được nữa.
drop policy if exists "Tam mo tai clip len" on storage.objects;

-- Kiểm tra: số video trong bucket (phải bằng số clip) và không còn chính sách tải lên cho anon.
select count(*) as so_video from storage.objects where bucket_id = 'clips';
select policyname from pg_policies where schemaname = 'storage' and tablename = 'objects' and policyname = 'Tam mo tai clip len';
