# Tag schema for DisGret motivation clips. Every clip gets one value per single-valued field.
THEMES = {  # theme -> (Vietnamese label shown in onboarding, default motive tags)
    'study':        ('Học tập, study with me', ['prove_self']),
    'discipline':   ('Kỷ luật, tự giác', ['prove_self']),
    'never_give_up':('Không bỏ cuộc', ['prove_self']),
    'family':       ('Gia đình, vì bố mẹ', ['family']),
    'money':        ('Kiếm tiền, kinh doanh', ['money_tuition', 'career']),
    'sport':        ('Thể thao (gym, bóng đá, võ, chạy…)', ['health', 'prove_self']),
    'talk':         ('Bài nói, bài học cuộc sống', ['prove_self']),
    'stoic':        ('Triết lý, khắc kỷ', ['prove_self']),
    'gentle':       ('Tông sáng, chữa lành', ['health']),
    'anime':        ('Anime, phim hoạt hình', ['passion']),
}
VIBE2THEME = {
    'Học tập': 'study', 'Học khuya / Study with me': 'study', 'Tông sáng – Light academia': 'study',
    'Kỷ luật / Discipline': 'discipline', 'Kỷ luật bản thân (VN)': 'discipline',
    'Không bỏ cuộc': 'never_give_up',
    'Gia đình – Học vì bố mẹ': 'family', 'Gia đình – Làm việc vì bố mẹ': 'family',
    'Kiếm tiền / Kinh doanh': 'money', 'Kiếm tiền (VN)': 'money',
    'Gym / Thể hình': 'sport', 'Calisthenics': 'sport', 'Bóng đá': 'sport', 'Boxing / Võ thuật': 'sport', 'Chạy bộ': 'sport', 'Bóng rổ / Mamba': 'sport',
    'Diễn thuyết / Speech': 'talk', 'Làm việc / Cuộc sống (VN)': 'talk',
    'Stoic / Triết lý': 'stoic', 'Dark / Cinematic edit': 'stoic',
    'Tông sáng – Hopecore': 'gentle', 'Tông sáng – Happycore': 'gentle', 'Tông sáng – Morning routine': 'gentle', 'Tông sáng – Chữa lành (VN)': 'gentle',
    'Anime edit': 'anime',
}
SPORT = {'Gym / Thể hình': 'gym', 'Calisthenics': 'gym', 'Bóng đá': 'football', 'Boxing / Võ thuật': 'boxing', 'Chạy bộ': 'running', 'Bóng rổ / Mamba': 'basketball'}
FORMATS = {'speech': 'Người thật nói, phỏng vấn', 'edit': 'Edit nhạc và câu chữ', 'study_with': 'Study with me, một ngày của ai đó',
           'story': 'Câu chuyện, hoạt hình', 'quote': 'Câu chữ trên nền tĩnh'}
ENERGY = {'calm': 'Nhẹ nhàng', 'warm': 'Ấm, tích cực', 'intense': 'Hừng hực'}
LANG = {'vi': 'Tiếng Việt', 'vi_sub': 'Có phụ đề Việt', 'en': 'Tiếng Anh', 'other': 'Ngôn ngữ khác'}
FLAGS = {'heavy_sad': 'Buồn nặng nề', 'loud': 'Âm thanh lớn, la hét', 'wealth': 'Khoe tiền bạc', 'fast_cuts': 'Cắt cảnh nhanh', 'long': 'Dài hơn 2 phút'}

def length_bucket(sec):
    return 's' if sec <= 30 else 'm' if sec <= 60 else 'l' if sec <= 120 else 'xl'
