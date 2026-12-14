# شطرنج Minimax في Godot 4

نفس لعبة بايثون (شطرنج 8×8 + Minimax + Alpha-Beta) بس بواجهة رسومية: ماوس، أنيميشن للحركة، تظليل آخر حركة والكش، نقط للحركات المتاحة، Undo، وسجل حركات.

## التشغيل
1. نزّل **Godot 4.3 أو أحدث** (النسخة العادية مش .NET): https://godotengine.org
2. افتح Godot واختار **Import** وحدد ملف `project.godot` من الفولدر ده.
3. حط صورك في فولدر `assets` (التفاصيل تحت).
4. دوس **F5** للتشغيل.

## القايمة والثيمات
أول ما تفتح اللعبة بتظهر **قايمة رئيسية**: اختار الثيم (4 كروت بمعاينة)، والوضع، ومستوى الصعوبة، وبعدين **PLAY**. اختيارك بيتحفظ للمرة الجاية. وأثناء اللعب تقدر تغيّر الثيم من القايمة الجانبية، وزر **Menu** بيرجّعك للقايمة.

## إضافة صورك (assets/themes)
```
assets/themes/
├── theme_1/                 ← Classic (فيه قطعك الوردي/الأخضر دلوقتي)
│   ├── board.png            صورة اللوحة كلها 8×8            (اختياري)
│   ├── light_square.png     خانة فاتحة                       (اختياري، لو مفيش board.png)
│   ├── dark_square.png      خانة غامقة                       (اختياري، لو مفيش board.png)
│   └── pieces/
│       ├── white_pawn.png  white_knight.png  white_bishop.png
│       ├── white_rook.png  white_queen.png   white_king.png
│       └── black_pawn.png  black_knight.png  black_bishop.png
│           black_rook.png  black_queen.png   black_king.png
├── theme_2/   (نفس الشكل)  ← Emerald
├── theme_3/   (نفس الشكل)  ← Midnight
└── theme_4/   (نفس الشكل)  ← Rose
```
- الصور png أو webp أو svg أو jpg. القطع يفضّل PNG بخلفية شفافة.
- **لوحة ناقصة** = بتتلوّن بألوان الثيم. **قطعة ناقصة** = بتتاخد من theme_1.
- الأسماء والألوان بتتغيّر من `scripts/themes.gd` بس (مفيش كود تاني بيتلمس).

## التحكم
- دوس على قطعتك فتظهر الخانات المتاحة (نقطة = حركة، حلقة = أكل)، ودوس على الخانة للحركة.
- الأوضاع: Human vs AI، AI vs AI، Human vs Human. لو لعبت بالأسود اللوحة بتتقلب.
- مستويات الصعوبة: Easy (عمق 1 + 30% حركة عشوائية)، Medium (عمق 3)، Hard (لحد عمق 6 بحد أقصى ثانية).
- الـ AI بيفكر في Thread منفصل فالشاشة مبتهنجش.

## الملفات
| الملف | شغلته |
|---|---|
| `scripts/chess_rules.gd` | قواعد الشطرنج + الـ Game Interface |
| `scripts/evaluation.gd` | دالة التقييم (قطع + مركز + تقدم البيادق) |
| `scripts/minimax.gd` | Minimax + Alpha-Beta + Iterative Deepening (مبيعرفش أي قواعد شطرنج) |
| `scripts/board_view.gd` | رسم اللوحة والقطع والتظليل والأنيميشن |
| `scripts/menu.gd` | القايمة الرئيسية (الثيمات والوضع والصعوبة) |
| `scripts/themes.gd` | تعريف الثيمات الأربعة وتحميل صورها |
| `scripts/game_settings.gd` | الإعدادات المحفوظة |
| `scripts/theme_preview.gd` | معاينة الثيم في القايمة |
| `scripts/main.gd` | القايمة الجانبية وإدارة الأدوار وتشغيل الـ AI |
| `tests/` | اختبارات بتتشغّل من غير شاشة |

## القواعد
شطرنج عادي بس من غير **Castling** ومن غير **En passant**، والبيدق لما يوصل آخر صف بيبقى وزير تلقائي. التعادل: بات، أو نفس المركز 3 مرات، أو ملوك بس (أو ملك + حصان/فيل)، أو 100 حركة لكل لاعب.

## الاختبارات (اختياري)
```
godot --headless --path . --script res://tests/run_tests.gd
godot --headless --path . --script res://tests/test_gui.gd
```
