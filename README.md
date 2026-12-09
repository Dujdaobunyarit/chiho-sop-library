# Chiho Menu SOP Library: handoff

A web "online library" where Chiho Ramen staff read menu SOP manuals, search by Thai or English menu name. Staff login `chiho` (read only), admin login `elle` (add, edit, delete menus, upload PDFs, manage users).

## Status (9 Dec 2026, 12:15 Bangkok)

| Part | State |
|---|---|
| Web page `index.html` | Done. Single file, no build step. Brand look from the Chiho template (Mushroom Grey #D8CEC1, Hickory #362015, Montserrat + Noto Sans Thai, real logo embedded). |
| Database `schema.sql` | Written, **not yet run**. Two attempts timed out waiting for the Supabase approval prompt. |
| Menu list `seed.sql` | Written, not yet run. 25 menu books. |
| SOP PDFs | All 15 files (146 pages) from the 4 SharePoint folders, in `sop-pdfs/chiho-sop-all.zip` and in elle's Mac `~/Downloads/chiho-sop-all.zip`. |
| Hosting | **Not yet published.** Plan: GitHub Pages under the Dujdaobunyarit account, same as bonchon-manager-game. Chrome was not signed in to GitHub. |
| Page images | Not yet imported (needs the steps below). |

## How it works

- Front end: static `index.html` on GitHub Pages (public code, no menu content inside it).
- Back end: Supabase project `gwzsjlxvvpuslevlfqdt` (bonchon-manager-game), new tables prefixed `chiho_`. Same pattern as the existing `qsc_` app: custom users + session tokens, every read and write goes through `security definer` RPC functions that check the token. Tables have RLS on with no policies, so the publishable key alone reads nothing.
- Manual pages are stored as JPEG data URLs (1600 px wide) in `chiho_pages`, fetched one page at a time only after login. Covers are small JPEG crops stored on `chiho_menus.cover`.
- Admin import uses pdf.js in the browser: admin picks PDFs, pages are rendered and uploaded.

## Finish in 4 steps

1. **Database**: run `schema.sql`, then `seed.sql`, in the Supabase SQL editor for project `gwzsjlxvvpuslevlfqdt`.
2. **Publish**: create a public repo (e.g. `Dujdaobunyarit/chiho-sop-library`), add `index.html` at the root, enable GitHub Pages (Settings > Pages > Deploy from branch `main` / root). URL becomes `https://dujdaobunyarit.github.io/chiho-sop-library/`.
3. **Import the manuals**: unzip `chiho-sop-all.zip`, open the site, log in as `elle`, press **จัดการ > นำเข้า PDF หลายไฟล์**, select all 15 PDFs, press **เริ่มนำเข้า**. Files are matched by their leading number (01–15) to `src_no`; the 72-page ramen/curry deck (07) is split into 11 books by page range automatically. Takes a few minutes.
4. **Test**: log in as `chiho`, search `เกี๊ยวซ่า`, `gyoza`, `ต้มยำ`, `tonkotsu`, open a book, read pages.

## Logins

- Staff: `chiho` / `Welcome1` (request typed "Welcoem1"; confirm with elle)
- Admin: `elle` / `Welcome1`
- Change passwords and add users in the app: จัดการ > ผู้ใช้.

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
