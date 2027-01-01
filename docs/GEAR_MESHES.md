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

## 문파 신물 투구·견갑 다시 뽑기 (2026-12-31)
- `helm_sect_<문파>` 15개를 16,000면 메시로 새로 만들어 바꿨다 (예전 것은 머리에 맞지 않아 파트 관으로 대신하고 있었다).
  맞춤 값은 `ArmorLooks.lua`의 `SECT_HELM_FIT` — { 머리 폭 대비 폭 배율, 머리 크기 배율로 된 중심 위치(X·Y·Z, +Z는 뒤통수), 앞뒤 기울기 }.
  메시나 맞춤 값이 없으면 예전 파트 관(`buildSectHelm`)으로 돌아간다.
- `pad_sect_<문파>` 15개 (새로 추가): 문파 갑옷(옷 이미지) 위 양어깨에 얹는 견갑. 팔 폭에 맞추고 높이는 따로 제한한다.
  세로로 선 견갑(`SECT_PAD_UP`: 화산·남궁·무당·종남·점창·팽가)은 90° 돌려 바깥을 보게 한다. 오른쪽은 180° 돌려 붙인다.
- 확인 방법: 기본 R15 인형에 `ArmorLooks.apply`로 입혀 앞·뒤·옆을 찍고, 플레이 테스트에서 `/최종 9`·`/문파 1~15`로 갈아입혀 실제 아바타로 다시 본다.

## 문파 투구·견갑 다시 맞춤 (2027-01-01)
- 투구 `helm_sect_huashan / diancang / murong / peng / zhuge`를 갑옷 옷 이미지 색에 맞춰 다시 뽑았다.
- 견갑 `pad_sect_*`: 무당 견갑 메시를 기본형으로 9문파는 텍스처만 다시 입혔다(`generate_texture`, SurfaceAppearance). 견갑은 위팔(LeftUpperArm/RightUpperArm)에 붙는다: 위팔 크기 × (1.35, 0.8, 1.55), 윗끝에서 위팔 높이의 0.28만큼 내려 바깥으로 12° (2027-01-01).
- 주의: Team Create에서 Studio가 저장 전에 닫히면 스크립트 변경과 일부 인스턴스가 사라질 수 있다. 생성 메시는 publishedAssetId로 `insert_asset` 해서 되살릴 수 있다.
