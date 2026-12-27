# 장비·복식 옷 이미지

- `python3 gen.py` → 갑옷 20종 + 직업 도포 5종의 셔츠·바지 템플릿(585×559) `out/<look>_shirt.png`, `out/<look>_pants.png`
- `python3 overlays.py` → 몸에 덧그리는 무늬 `out/ov_*.png` (벨트·신발·목걸이·망토 뒷면). `*_tint`는 흰색으로 그려 아이템 색으로 물들이고, `*_fix`는 제 색 그대로.
- 올린 이미지 id는 `ids.txt`. 게임에서는 `ArmorLooks.lua`의 `CLOTH`(갑옷)·`OV`(무늬), `Costumes.lua`의 `Costumes.CLOTH`(직업 도포)가 쓴다.

R15 캐릭터의 외형:
- 도포·갑옷: 셔츠·바지 옷 이미지 (몸을 감싸던 파트 없음)
- 벨트·신발·목걸이: 몸 부위 면에 그린 무늬(Decal, 이름 LCGearDecal)
- 망토: 얇은 천 가운데 판 + 아래로 퍼지는 양옆 자락 + 뒷면 무늬
- 투구: 머리에 붙는 작은 메시 / 방패: 아래팔 바깥의 작은 메시 / 견갑: 없음(옷에 그려 있음)
- 무기: 3D 모델 그대로

이미지를 고쳐 다시 올리면 `ids.txt`와 위 표들의 id를 바꾼다.
