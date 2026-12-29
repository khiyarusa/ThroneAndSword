# Throne and Sword — بسته‌ی گرافیکی برش ۰۰ تا ۰۹

ساخته‌ی Khiyar، آرت اوریجینال سلطنتی مملوکی. هیچ دارایی Lilith کپی نشده است.
مرجع اول اسکرین‌شات‌های امین، بعد Rise of Kingdoms.

## پالت ثابت
- سنگ کرمی: #9E8C73
- سنگ تیره: #736652
- فیروزه‌ای گنبد: #268C8C
- زرشکی پرچم و شنل: #7A1F2B
- طلایی: #D4A640
- چوب تیره: #59381F
- سبز طبیعی تیره: #2E4A2E
- نور: خورشید گرم از بالا و چپ، سایه‌ی تماس زیر هر دارایی

## پرتره‌های فرمانده — portraits/ — PNG 1408x1760
- commander_1.png — میانسال، عمامه‌ی سفید و جواهر سبز، شنل زرشکی — صفحه‌ی فرمانده
- commander_2.png — جوان‌تر، کلاهخود و عمامه‌ی زرشکی، شنل سبز تیره — صفحه‌ی فرمانده
- commander_3.png — مسن‌تر، ریش سفید و عصای فرماندهی — صفحه‌ی فرمانده
- commander_4.png — تنومند، تاج طلایی و نشان خورشید — صفحه‌ی فرمانده

## اسپرایت ساختمان شهر — sprites/buildings/ — PNG شفاف، عرض 400
- keep.png — ارگ سلطنتی
- wall_tower.png — دیوار و برج
- gate.png — دروازه‌ی شهر
- market.png — بازار
- barracks.png — سربازخانه
- farm.png — مزرعه
- lumber.png — چوب‌بری
- quarry.png — معدن سنگ
- gold_mine.png — معدن طلا
- hospital.png — بیمارستان
- warehouse.png — انبار
- temple.png — معبد و مناره

## دارایی نقشه — sprites/map/ — PNG شفاف ایزومتریک
- city_small.png / city_medium.png / city_large.png — شهر بازیکن در سه سطح
- barbarian_camp.png — کمپ بربر
- node_food.png / node_wood.png / node_stone.png / node_gold.png — گره‌های منابع
- trees.png — خوشه‌ی درخت
- mountain.png — کوه
- oasis.png — واحه
- watchtower.png — برج دیده‌بانی

## مدل سه‌بعدی سبک — models/ — OBJ+MTL، واحد متر، Y-up
- wall_tower.obj / wall_tower.mtl — دیوار و دو برج، 306 رأس و 208 وجه
- gate.obj / gate.mtl — دروازه‌ی سلطنتی، 274 رأس و 184 وجه
- make_wall_tower.py — اسکریپت تولید procedural دیوار و برج

## نکته‌ی پیاده‌سازی برای ایجنت Moz3
- اسپرایت‌ها شفاف‌اند؛ لنگر پایین-مرکز، مقیاس با عرض 400 پیکسل ساختمان و حدود 440 پیکسل دارایی نقشه سازگار است.
- برای گوشی ضعیف نسخه‌ی کوچک‌تر 256 پیکسلی در بیلد ساخته شود؛ اصل فایل‌ها همین‌هاست.
- پرتره‌ها پس‌زمینه‌ی تیره دارند و مستقیم در قاب فرمانده می‌نشینند.

## بسته‌ی دوم، قوی‌تر — 2026-12-28
### واحدهای ارتش — sprites/units/ — PNG شفاف ایزومتریک
infantry_idle/march/attack، cavalry_idle/charge/attack، archers_idle/shoot، spearmen_idle/defend، catapult، siege_tower
### کاشی زمین — sprites/tiles/ — PNG شفاف لوزی ایزومتریک
tile_grass، tile_desert، tile_rock، tile_road، tile_river، tile_coast، tile_forest، tile_wheat
### رابط کاربری سلطنتی — sprites/ui/ — PNG شفاف، بدون متن
panel_frame، button، icon_food، icon_wood، icon_stone، icon_gold، commander_star، alliance_emblem، banner، crown، trophy، key_lock
### افکت‌ها — sprites/fx/ — PNG شفاف سبک
fx_fire، fx_golden_lightning، fx_march_dust، fx_battle_impact، fx_heal، fx_arrow_rain، fx_smoke، fx_victory

## QA فریم‌های واحد ارتش — معیار Agent Sprite Forge، فقط Pixia و Throne
- هر دوازده فریم روی بوم یکدست 512x512 با لنگر پایین-مرکز و جای پای ثابت y=512 نرمال شدند: sprites/units_qa/
- پس‌زمینه‌ی شفاف واقعی بررسی شد، آلفای گوشه‌ها صفر است؛ جهت نور همه از بالا و چپ.
- شیت هر واحد: sheet_infantry، sheet_cavalry، sheet_archers، sheet_spearmen، sheet_siege
- تایمینگ پیشنهادی: idle حلقه‌ی 800ms، march/charge حلقه‌ی 600ms، attack/shoot یک‌بار 500ms، defend ثابت.
- گزارش کامل: sprites/units_qa/qa_report.json

## مارش فرمانده جلوِ ارتش
- sprites/march/commander_march_1.png تا commander_march_4.png — چهار فرمانده سوار بر اسب، بوم 512x512 شفاف، لنگر پایین-مرکز، متناظر با commander_1 تا commander_4.
- آرایش مارش: فرمانده‌ی انتخاب‌شده جلو و بزرگ‌تر، نیروها پشتش به ترتیب نوع ارتش، سواره و کماندار و پیاده. پیاده‌سازی آرایش با ایجنت Moz3.

## پاس ۰۲، اولویت‌های گیت
- sprites/tiles2/ — هشت کاشی زمین ایزومتریک 2:1، 512x256 شفاف: paving, grass, desert, road, plaza, dirt, sand, water
- sprites/citylife/ — دوازده اسپرایت زندگی شهر شفاف: citizens, cart, fountain, palm, cypress, street_lamp, market_stall, well, lion_statue, bunting, crates, brazier
- sprites/ui9/ — دوازده قطعه‌ی UI نه‌برش بدون متن: panel_large/small, button_crimson/gold, progress_bar, avatar_frame, commander_card, divider, corner_ornament, title_bar, name_plate, emblem_frame
- sprites/barbarians/ — هشت فریم واحد بربر شفاف: idle, run, attack, chief, archers, spearmen, campfire, ram
- باقی درخواست‌ها برای دور بعد: فرمانده‌های ۵ تا ۸، ساختمان‌های اضافی، آیکون مهارت و تجهیزات، افکت نبرد بیشتر، اضافات نقشه، لوگوی عنوان.

## پاس ۰۳، درخواست‌های ۱۱ تا ۱۳ و فرمانده‌های ۵ تا ۸
- sprites/territory/ — هشت روبان و نشان مرز قلمرو اتحاد شفاف
- sprites/outskirts/ — هشت منظره‌ی حلقه‌ی بیرونی شهر شفاف
- sprites/march_solid/ — چهار فرمانده‌ی سوار مارش با بدن توپر و غیرشفاف، بوم 512x512، جایگزین نسخه‌ی شبح‌مانند
- sprites/portraits2/ — فرمانده‌های ۵ تا ۸: زن فرمانده، کماندار، دریایی، مهندس محاصره

## پاس ۰۴
- sprites/march_solid/commander_march_5.png تا commander_march_8.png — سوار جامد هم‌سبک solid_1 تا solid_4، بوم 512x512
- sprites/territory_tile/ — border_ribbon_tile و border_stone_tile در 256x64، territory_fill_crimson و territory_fill_turquoise در 256x256، tileable
- sprites/map_extras/ — barbarian_camp_ruins, forest_edge, rocky_ridge, oasis_large
- sprites/title/title_lockup.png — تایتل لاکاپ بدون متن، فضای خالی وسط برای نام بازی

## پاس ۰۵، دارایی‌های بازمانده
- sprites/buildings2/ — دوازده ساختمان اضافی شفاف
- sprites/icons/ — دوازده آیکون مهارت و تجهیزات
- sprites/battle/ — fx_arrow_volley, fx_shield_wall, fx_smoke_fire, fx_banner_break, barbarian_cavalry, archers_release, spearmen_charge, infantry_column
- sprites/map_extras2/ — walled_pass, great_bridge, ford, road_segment, alliance_banner_structure, lighthouse, abandoned_mine, caravan_camp

## پاس ۰۷
- sprites/battle_readable/ — هشت واحد نبرد خوانا و متمایز
- sprites/border_natural/ — هشت قطعه مرز منحنی طبیعی
- sprites/city_ground/ — هشت کاشی زمین شهر پیوسته
- sprites/commander_panel/ — هشت عنصر پرکننده پنل فرمانده

## پاس ۰۸
- sprites/squads/ — هشت بلوک اسکواد متراکم چندسربازه
- sprites/city_wall/ — هشت قطعه حلقه دیوار شهر پیوسته
- sprites/portraits_full/ — چهار پرتره فرمانده تمام‌قاب بدون برش
- sprites/minimap_border/ — مینی‌مپ نقاشی‌شده، قاب، نوار مرز خوانا، نشان‌ها، قطب‌نما

## پاس ۰۹
- sprites/portraits_full2/ — commander_full_5 تا 8
- sprites/battle_march/ — اسکواد بربر کماندار/نیزه‌دار، ستون مارش، حلقه انتخاب، نشان فرمانده، پرچم ارتش
- sprites/ground_seamless/ — زمین بدون درز، نوار درخت، لبه ساحل، کانال
- sprites/ui_city_dense/ — گوشه قاب، حالت دکمه‌ها، خانه متراکم، بازار شلوغ، میدان پر، پس‌زمینه پنل فرمانده

## پاس ۱۰
- sprites/march_full/ — commander_march_full_5 تا 8 سوار جامد
- sprites/city_life_walk/ — شهروند، نگهبان، کارگر، شتر، قایق، گاری، زن کوزه، کودک و سگ
- sprites/seamless_variants/ — هشت واریانت زمین بدون درز نقشه
- sprites/battle_ui/ — نوار HP بزرگ، پیپ مهارت، پلاک نام کوچک، مرز نقطه‌چین ظریف، ردیف تجهیزات، کارت فهرست، قاب پرتره

## بسته زنده‌سازی، حکم تازه امین
- sprites/menu_alive/ — منوی متحرک و آیکون زنده
- sprites/city_alive/ — شهر زنده: فواره، آسیاب، دود، پرچم، بازار، ساعت، دروازه، چراغ
- sprites/map_alive/ — مرز اتحاد قرمز و آبی، ابر، پرنده، رود و قایق، کوه و مه، جنگل، آتشفشان
- sprites/music_celebration/ — طبل، شیپور، عود، آتش‌بازی، باران سکه، حلقه پیروزی، تاج، نت موزیک
- MUSIC-DIRECTION.md — جهت موزیک و صدا
- بودجه: حجم تا ۵۰۰MB، سقف RAM ۸۰۰MB؛ منطق کاملا کپی مکانیک Rise of Kingdoms، هنر و نام اوریجینال، بدون دارایی Lilith

## بسته پاس ۱۲
- sprites/border_continuous/ — مرز پیوسته قرمز و آبی با پرچم و پلاک، گوشه، دروازه، برجک، سنگ مرز، مشعل
- sprites/march_battle_readable/ — فرمانده سوار جامد مات، ستون منظم، دود و گرد سبک شفاف، برخورد شمشیر
- sprites/alliance_panel/ — پر کردن پنل اتحاد
- sprites/city_map_alive2/ — خیابان و باغ و بیرون دیوار زنده، پلاک کوچک، کارت کامل، منوی خلوت
- بودجه: حجم تا ۵۰۰MB، RAM تا ۸۰۰MB، کیفیت اول؛ گیت بسته، مرحله ۱۰ به بعد ممنوع

## بسته پاس ۱۳
- sprites/border_thin/ — مرز باریک تخت سطح زمین قرمز و آبی، نه دیوار
- sprites/march_hp/ — ستون مرتب، HP کوچک چسبیده، نشان فرمانده
- sprites/outskirts_alive/ — بیرون شهر زنده مزرعه جاده کاروان روستا
- sprites/ui_clean/ — کارت تمیز، پلاک خیلی کوچک، چت و پنل روشن، منوی بدون آتش
- گیت بسته، مرحله ۱۰ به بعد ممنوع
