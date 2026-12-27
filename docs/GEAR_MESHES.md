# 장비 3D 메시 (2026-12-27)

Roblox Studio AI 메시 생성(generate_mesh)으로 만든 장비 외형. 메시는 플레이스 안에만 있다 (git에는 코드만):

- `ReplicatedStorage.GearMeshes` — 방어구 메시 25개 (회전 없이 저장, 앞면 = -Z)
  - 투구 `helm_cap / helm_iron / helm_crest / helm_xuan / helm_demon`
  - 흉갑 `chest_vest / chest_lamellar / chest_ming / chest_xuan / chest_demon`
  - 견갑 `pad_leather / pad_iron / pad_ming / pad_xuan / pad_demon` (오른쪽은 180도 돌려 붙인다)
  - 방패 `shield_round / shield_kite / shield_turtle / shield_xuan / shield_demon`
  - 무기 원본 `w_*` (아래 WeaponModels를 만든 재료)
- `ReplicatedStorage.WeaponModels` — 새 메시 무기 15개: 4단계 `jade_sword phoenix_bow jade_fan dragon_guandao thunder_zither`(예전엔 3단계 모델을 같이 썼다),
  5단계 `xuan_sword silkworm_bow xuan_fan xuan_glaive silkworm_zither`, 6단계 `demon_sword blood_dragon_bow blood_fan demon_ji demon_zither`.
  각 모델은 투명한 `Root`(PrimaryPart, `Grip` 어태치먼트) + 용접된 메시 파트. 같은 종류의 기존 모델(steel_sword·dragon_bow·bagua_fan·guandao·phoenix_zither)의 Grip·방향·길이에 맞췄다.

맞춤 값은 `ServerScriptService/ArmorLooks.lua` 머리말의 `HELM_MESH / CHEST_FIT / PAD_W / SHIELD_MESH`.
메시가 없으면(폴더가 빠지면) 예전 파트 외형으로 돌아간다. 투구를 쓰면 아바타 머리카락·모자와 직업 복식의 머리 장식을 숨긴다.

## 문파 신물 (2026-12-27)
- `ReplicatedStorage.GearMeshes`: `chest_sect_<문파>`, `helm_sect_<문파>` (15문파 × 2)
- `ReplicatedStorage.WeaponModels`: `sect_<문파>_<직업>` 75개
- 무기 메시 원본(`w_*`)은 `ServerStorage.GearMeshesRaw`로 옮겼다 (클라이언트에 복제하지 않게). 생성 태그 목록: `tools/sect_tags.txt`
