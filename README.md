# MEMO — วิธีขึ้นเว็บจริง

เว็บนี้ประกอบด้วย 3 ส่วน ใช้แพ็กเกจฟรีทั้งหมด ไม่ต้องใช้บัตรเครดิต

| ส่วน | บริการ | หน้าที่ |
| --- | --- | --- |
| หน้าเว็บ + เซิร์ฟเวอร์แชท | Vercel | โฮสต์ `public/` และรัน `api/chat.js`, `api/config.js` |
| แชทบอท | Groq (แพ็กเกจฟรี) | ตอบแชท เก็บ API key ไว้ที่เซิร์ฟเวอร์เท่านั้น |
| ชุมชน | Supabase | ฐานข้อมูลโพสต์ ความคิดเห็น กอด รายงาน + ล็อกอินแบบไม่ระบุตัวตน |

```
memo-web/
├── public/index.html      ตัวแอป
├── public/privacy.html    ร่างนโยบายความเป็นส่วนตัว (ต้องแก้ก่อนเปิดใช้)
├── api/chat.js            เรียก Groq API (system prompt + เครื่องมือการ์ด อยู่ที่นี่)
├── api/config.js          ส่งค่า Supabase URL / anon key ให้หน้าเว็บ
├── supabase/schema.sql    ตาราง + สิทธิ์ (RLS) + กันสแปม
└── vercel.json
```

## ขั้นที่ 1 · ตั้งฐานข้อมูลชุมชน (Supabase) ~10 นาที

1. สมัครที่ https://supabase.com → **New project** เลือก Region **Southeast Asia (Singapore)**
2. เมนู **SQL Editor** → New query → วางเนื้อหาไฟล์ `supabase/schema.sql` ทั้งไฟล์ → **Run**
3. เมนู **Authentication → Sign In / Providers** → เปิด **Allow anonymous sign-ins**
4. เมนู **Project Settings → API** จดค่า 2 อย่าง: **Project URL** และ **anon public key**

## ขั้นที่ 2 · ขอ Groq API key (ฟรี) ~5 นาที

1. สมัครที่ https://console.groq.com (ไม่ต้องใช้บัตรเครดิต)
2. เมนู **API Keys → Create API Key** แล้วคัดลอกเก็บไว้ (ห้ามใส่ในไฟล์ หรือส่งให้ใคร)
3. แพ็กเกจฟรีจำกัดจำนวนครั้งต่อนาที/ต่อวัน ใช้เกินจะขึ้น error ไม่มีการเก็บเงิน ดูโควตาได้ที่ Settings → Limits

## ขั้นที่ 3 · ขึ้นเว็บด้วย Vercel ~10 นาที

1. อัปโหลดโฟลเดอร์นี้ขึ้น GitHub (repo แบบ Private ก็ได้)
2. สมัคร https://vercel.com ด้วยบัญชี GitHub → **Add New → Project** → เลือก repo นี้
3. Framework Preset: **Other** (ไม่ต้องตั้ง build command)
4. ก่อนกด Deploy ใส่ **Environment Variables**:

| ชื่อ | ค่า |
| --- | --- |
| `GROQ_API_KEY` | key จากขั้นที่ 2 |
| `SUPABASE_URL` | Project URL จากขั้นที่ 1 |
| `SUPABASE_ANON_KEY` | anon public key จากขั้นที่ 1 |
| `MEMO_MODEL` (ไม่บังคับ) | ค่าเริ่มต้น `openai/gpt-oss-120b` เปลี่ยนเป็นโมเดลอื่นของ Groq ที่รองรับ tool use ได้ |
| `MEMO_RATE_PER_MIN` (ไม่บังคับ) | จำนวนข้อความแชทต่อนาทีต่อ IP ค่าเริ่มต้น 15 |

5. **Deploy** → ได้ลิงก์ `https://ชื่อโปรเจกต์.vercel.app` ใช้งานได้ทันที
6. (ไม่บังคับ) ผูกโดเมนของตัวเองที่ **Settings → Domains**

ทดสอบหลัง deploy: เปิดเว็บ → ติ๊กยินยอม → ส่งแชท 1 ข้อความ → โพสต์ในชุมชน 1 โพสต์ แล้วเปิดจากอีกเครื่องดูว่าเห็นโพสต์

## การดูแลชุมชน

- ลบโพสต์หรือความคิดเห็นใดก็ได้ที่ Supabase → **Table Editor** → `posts` / `comments`
- โพสต์ที่ถูกรายงาน 3 ครั้งจะถูกซ่อนในแอปอัตโนมัติ ดูรายการได้ด้วยคำสั่งท้ายไฟล์ `schema.sql`
- กันสแปม: คนหนึ่งโพสต์ได้ 5 โพสต์ และคอมเมนต์ได้ 20 ครั้ง ต่อ 10 นาที ถ้าโดนสแปมหนัก เปิด CAPTCHA ใน Supabase (Authentication → Attack Protection)

## ก่อนเปิดให้ประชาชนใช้จริง (สำคัญ)

- [ ] แก้ `public/privacy.html` ให้นักกฎหมายตรวจ และใส่ชื่อ/ช่องทางติดต่อผู้ให้บริการ (ข้อมูลสุขภาพจิตเป็นข้อมูลอ่อนไหวตาม PDPA มาตรา 26)
- [ ] ปรึกษา อย. ว่าฟีเจอร์คัดกรองเข้าข่ายซอฟต์แวร์เครื่องมือแพทย์หรือไม่
- [ ] เปลี่ยนข้อคำถาม PHQ-9 / GAD-7 เป็นฉบับภาษาไทยที่ผ่านการตรวจสอบแล้ว
- [ ] ให้นักจิตวิทยาหรือจิตแพทย์ลองคุยกับแชทบอทในหลายสถานการณ์ โดยเฉพาะกรณีเสี่ยงทำร้ายตัวเอง
- [ ] กำหนดผู้ดูแลชุมชน และเวลาที่จะเข้าตรวจรายงาน
- [ ] เช็กเงื่อนไขการใช้งานและการเก็บข้อมูลของ Groq ให้ตรงกับที่เขียนในนโยบายความเป็นส่วนตัว

## ทดสอบในเครื่อง (สำหรับนักพัฒนา)

```bash
npm i -g vercel
vercel link
vercel env pull .env.local   # ดึง env จาก Vercel
vercel dev                   # เปิด http://localhost:3000
```
