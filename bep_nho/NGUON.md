# Nguồn tài sản

Mã gameplay, biểu tượng và giao diện trong prototype do dự án tự dựng. Chữ món ăn dùng nhãn văn bản; không lấy ảnh, âm thanh, mô hình hoặc mã từ APK Merge Cooking.

## assets/chains/ (acc3, 21/12/2026)
49 hình món (7 chuỗi × 7 cấp) + chest.svg, chest_open.svg: tự vẽ bằng hình khối SVG, sinh ra bởi prototype/tools/make_chain_svgs.py. Không lấy hình của game nào.

## Màn hình chờ (acc3, 21/12)
- assets/splash.png (1080x1920): tự dựng bằng tools/make_splash.gd từ icon.svg của dự án + phông mặc định có sẵn trong Godot (giấy phép OFL). Không dùng hình/chữ của game khác.

- assets/customers/0-5.svg: ảnh đại diện 6 khách hàng (phong cách người Việt, Bà Ba đội nón lá) — Claude acc2 tự vẽ bằng code (tools/make_customer_svgs.py), 21/12/2026.

- assets/vo.svg: ảnh "Vợ" cho bản bạn bè (người chơi nam) — Claude acc3 tự vẽ bằng code, 22/12/2026.

- assets/customers/6-24.png, chong.png, vo.png, guide_nhi_anh.png, characters/nhi_anh_tam.png: cắt + tách nền từ tranh 24 nhân vật chủ gửi 22/12/2026 (gốc: ve_tranh/goc/nhan_vat_24_20261222.png).

- assets/pets/meo_{chuot,gao,xoai,maymay}_*.png: tô lại lông từ tranh meo_tam / meo_vang của chủ (ve_tranh/to_long_pet.py, Claude acc3, 22/12/2026).
- 0.9.0 (22/12/2026): 28 hình món Việt assets/chains/{comtam,bun,che,banhque}_*.svg do acc2 tự vẽ bằng mã SVG; sân trang trí vẽ bằng code (trang_tri.gd); lời chuyện khách tự viết.
- assets/town/k7_1..6.png (22/12/2026): tranh khu Bãi biển chủ nhờ vẽ bằng AI, cắt từ ve_tranh/goc/khu7_baibien_20261222.png.
- assets/nen_bep.jpg: vẽ lại kiểu ảnh chụp từ ảnh "BẾP NHỎ" chủ gửi, bằng FLUX.2-klein-4B (Apache 2.0) chạy trên máy nhà D:\AI_ve_tranh (Claude acc3, 22/12/2026).
- assets/than/*.png (22/12/2026): toàn thân 19 khách + 2 đầu bếp + 2 người làm vườn, acc2 vẽ bằng FLUX.2-klein-4B tại máy, mẫu là tranh 24 nhân vật và ảnh dáng người chủ gửi (ve_tranh/goc/nhan_vat_24_20261222.png, than_nguoi_mau_20261222.png).
- assets/canh/*.jpg (22/12/2026): 9 tranh khu cho hoạt ảnh chuyển khu, acc2 vẽ bằng FLUX.2-klein-4B tại máy, mẫu là tranh khu có sẵn trong assets/town.
- assets/nut/*.png (22/12/2026): 7 biểu tượng 3D màn nhà hàng, acc2 vẽ bằng FLUX.2-klein-4B tại máy.
- assets/nut/{vongquay,thucung,thuthach,banmon,nhahang,capnhat,kho}.png, assets/chains/*.png (77), assets/machines/0..10.png, assets/do/*.png (23/12/2026): tự dựng bằng Blender (acc1, acc1tabA, acc2), mã nguồn ở blender_mon/ và ve_tranh/may_3d. Không dùng model của người khác.
- assets/town/*.png (48, đủ 8 khu) và assets/nen_bep.jpg (23/12/2026): acc1tabA / acc1 tự dựng bằng Blender, mã ở ve_tranh/khu_3d và blender_mon/acc1/nen.py.
- assets/nut/*.png (14, vẽ lại 23/12/2026): acc3 tự dựng bằng Blender, mã ở blender_mon/acc3.
- assets/quay/*.webp (23/12/2026): acc2tabA tự dựng bằng Blender, mã ở vong_quay_3d/vong.py + gom.py. Không dùng model của người khác.
- assets/sfx/quay_go_0..7.wav: cắt từ "prize wheel" của tony_bear, CC0, https://freesound.org/people/tony_bear/sounds/274007/
- assets/sfx/quay_trung.ogg: "Tada Fanfare F" của plasterbrain, CC0, https://freesound.org/people/plasterbrain/sounds/397354/
- assets/icon/*.png và 10 hình món vẽ lại trong assets/chains (23/12/2026): acc2 tự dựng bằng Blender, mã ở blender_mon/icon và blender_mon/acc2/mon_congthuc.py.

## Sự kiện lễ (0.9.5, 23/12/2026)
- assets/le/*.png, assets/nut/sukien.png: tự dựng bằng Blender (blender_mon/acc2b/le.py), không dùng hình hay model ngoài.

## Bản 0.9.6 (23/12/2026)
- assets/hop_com.png: acc1tabB tự dựng bằng Blender (moi_1c/hinh.py). assets/nut/nhandoi.png: acc3 ghép từ hình máy của mình.
- assets/nhac/nen_*.ogg, assets/sfx/build.ogg, applause.ogg: xuất từ chính mã tạo nhạc / tiếng của game (music.gd, sfx.gd), không lấy của ai.
