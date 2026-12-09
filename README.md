# ห้องสมุด Chiho (Chiho Menu SOP Library)

A web "online library" where Chiho Ramen staff read menu SOP manuals, search by Thai or English menu name. Staff login `chiho` (read only), admin login `elle` (add, edit, delete menus, upload PDFs, manage users).

## Status (9 Dec 2026, live)

**URL: https://dujdaobunyarit.github.io/chiho-sop-library/**

| Part | State |
|---|---|
| Web page `index.html` | Live on GitHub Pages (repo `Dujdaobunyarit/chiho-sop-library`). Name: ห้องสมุด Chiho. |
| Database | `schema.sql` + `seed.sql` applied to Supabase project `gwzsjlxvvpuslevlfqdt`. 25 menu books, logins `chiho` and `elle`. |
| Page images | All 25 books imported (pages rendered at 1600 px, covers cropped). |

## How it works

- Front end: static `index.html` on GitHub Pages (public code, no menu content inside it).
- Back end: Supabase project `gwzsjlxvvpuslevlfqdt` (bonchon-manager-game), new tables prefixed `chiho_`. Same pattern as the existing `qsc_` app: custom users + session tokens, every read and write goes through `security definer` RPC functions that check the token. Tables have RLS on with no policies, so the publishable key alone reads nothing.
- Manual pages are stored as JPEG data URLs (1600 px wide) in `chiho_pages`, fetched one page at a time only after login. Covers are small JPEG crops stored on `chiho_menus.cover`.
- Admin import uses pdf.js in the browser: admin picks PDFs, pages are rendered and uploaded.

## How people get in

- **Learners (ผู้เรียน)**: scan the QR poster (`QR-ห้องสมุด-Chiho.png`) and the library opens, no login. The QR link carries a secret key; the page saves it on the phone, so later visits open straight away. Read-only. Anyone without the QR sees only the admin login page.
- **Admin**: open the site and log in as `elle` / `Welcome1`. Learners who scanned can also tap **แอดมิน** at the top right.
- A staff password account `chiho` / `Welcome1` also exists (read-only); it is not needed for the QR.

## Admin tools (จัดการ)

- **เมนูทั้งหมด / เพิ่มเมนู**: add, edit, delete menus; upload a new PDF to replace pages (pick a page range for the 72-page ramen deck).
- **นำเข้า PDF หลายไฟล์**: bulk import, matched by the leading number (01–15) to `src_no`.
- **ผู้ใช้**: add users, change passwords and roles.
- **QR ผู้เรียน**: show, copy or download the learner QR. **สร้างคิวอาร์ใหม่** changes the key: every printed QR stops working and phones that scanned it are signed out.
- **เวลาเปิดปิด**: open 24 hours, closed until further notice, or open on chosen days between two times (Bangkok time; a close time earlier than the open time means overnight). Outside the hours learners see "ห้องสมุด Chiho ปิดอยู่" with the opening times. Enforced in the database; admins always get in.

## Tests run (9 Dec 2026)

QR key login, wrong key refused, learner cannot use admin functions, reserved `_learner` account cannot be edited, deleted or logged in with a password, closed / scheduled / overnight hours, admin access while closed, Thai and English search (tone marks ignored), mobile layout, reader on mobile.

## Menu books (seed.sql)

| Category | Books | Source file |
|---|---|---|
| ราเมง Ramen | Hokkaido Shio (p3–10), Chubu Shoyu (11–17), Kyushu Tonkotsu (18–23), Kyushu Spicy Tonkotsu (24–30), Kanto Tantan (31–39), Tom Yum (40–46), Kansai Tori Paitan (47–52), Zaru (53–57), Hiyashi Chuka (58–64) | 07 เมนูราเมงและข้าวแกงกระหรี่ |
| ข้าว Rice | Spicy Karaage Curry Rice (65–70) | 07 |
| ท็อปปิ้งเพิ่ม Add-on | Add-on items (71–72) | 07 |
| ของทานเล่น Appetizers | Gyoza, French Fries, Crispy Fried Shrimp, Cheesy Lava Ebi, Takoyaki (7 Dec version, shows "ใหม่"), Ika Stick, Karaage | 08–14 |
| เครื่องดื่ม Drinks | Green Tea | 15 |
| เตรียมวัตถุดิบ Preparation | Vegetable prep, Chicken Soup, Vegetable Soup, Sous-vide Pork Collar, Sous-vide Chicken Breast, Shoyu Egg | 01–06 |

Each book has Thai/English names plus search aliases (e.g. gyoza, kyoza, เกี๊ยว). Search ignores Thai tone marks, so `เกียวซา` also finds เกี๊ยวซ่า.

## Source

SharePoint (Minor, owner Tossaporn Songkor): `Documents/CHIHO/{Appetizers, Drink, Preparation, Rice}`. Internal Minor Food material: keep the repo free of PDFs/images; content lives only behind the login.
