# แนวทางทำภาพของเกม

โทนภาพ: สว่าง อบอุ่น ฟุ้งน้อย (ทีมเลือกไว้ อย่าเปลี่ยน) · แบบภาพ: ตัวละครเป็นสไปรต์ pixel ยืนในฉาก 3D (HD-2D)

## กติกา (สรุปจากที่รีเสิร์ช)

1. **ไม่โรยจุดสุ่มทีละพิกเซล** รายละเอียดทุกชิ้นเป็นกลุ่มพิกเซลที่ออกแบบรูปไว้ และเว้นที่ว่างระหว่างกลุ่ม → `Tiles.strew()`
2. **สีน้อย ไล่สีแบบเลื่อนเฉด** ผิวหนึ่งใช้ 5 ขั้น เงาไปทางม่วงฟ้า แสงไปทางเหลือง → `Tiles.ramp()` (ไม่ใช้ `darkened()/lightened()` ตรง ๆ)
3. **ขนาดพิกเซลเท่ากันทั้งฉาก** 24 พิกเซลต่อเมตร เท่ากับตัวละคร → `Tiles.PPM`, `Walker.PX`
4. **เส้นขอบเป็นสีเข้มของวัตถุเอง** ไม่ใช่เส้นดำเท่ากันหมด → `Px.outline()` และขอบจากความลึกใน `screen_fx.gdshader`
5. **แสงเป็นขั้น** (toon) มาจากทิศเดียว ขอบที่ยื่นรับแสงเป็นเส้น → `lighting.gdshaderinc`, `surface.gdshader`
6. **สิ่งมีชีวิตเป็นสไปรต์ ของใช้เป็นโมเดล** ที่มีรูปทรงจริง ไม่ใช่กล่องติดรูป → `Diorama.mdl()`
7. ฉากต้องมีของเล็ก ๆ ขยับ และเงาเมฆ พื้นกว้างจะได้ไม่แบน

## ที่มา

- David Holland, 3D pixel art rendering: https://davidholland.netlify.app/articles/3d-pixel-art-rendering
- Slynyrd Pixelblog 2 (texture): https://www.slynyrd.com/blog/2018/2/15/pixelblog-2-texture
- Slynyrd Pixelblog 28 (side view tiles): https://www.slynyrd.com/blog/2020/5/21/pixelblog-28-side-view-tiles
- Pixel Joint, The Pixel Art Tutorial: https://pixeljoint.com/forum/forum_posts.asp?TID=11299
- 80.lv, Project Shadowglass: https://80.lv/articles/interview-how-project-shadowglass-creates-its-impossible-fully-3d-pixel-art-look
- Unreal Engine, Octopath Traveler HD-2D: https://www.unrealengine.com/en-US/spotlights/octopath-traveler-s-hd-2d-art-style-and-story-make-for-a-jrpg-dream-come-true
- Why AI pixel art looks fake: https://dev.to/handsupmin/why-ai-pixel-art-looks-fake-and-how-i-turned-it-into-real-pixel-art-5b1b

## เพิ่มโมเดลใหม่

1. เขียนฟังก์ชันใหม่ใน `tools/blender/build_models.py` (มี `@model` นำหน้า) แล้วสั่ง
   `pip install bpy` และ `python tools/blender/build_models.py <ชื่อ>` จะได้ `assets/models/<ชื่อ>.glb`
2. วางในฉากด้วย `mdl("<ชื่อ>", ตำแหน่ง, {"paint": สี, "rot": องศา})`
3. ดูทุกโมเดล: `godot --path . -- --preview <dir> gallery <หน้า>`
