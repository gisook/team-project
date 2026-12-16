# 가구 배치 및 충돌 편집

## 구성

- `scenes/objects/furniture/furniture.tscn`: 재사용 가능한 StaticBody2D 가구 기본 씬.
- `Visual` (TileMapLayer): 기존 test1 FurnitureLayer와 동일한 16×16 이미지 타일을 사용한다.
- `furniture_tileset.tres`: 기존 FurnitureLayer TileSet을 그대로 외부 리소스로 분리한 것.
- `CollisionShape2D` / `CollisionPolygon2D`: 가구의 움직일 수 없는 물리적 범위를 정의한다.
- `checkout_counter.tscn`: L자 계산대 (7개 기존 이미지 칸, 충돌 사각형 2개).
- `product_shelf.tscn`: 상품 진열대 (6개 기존 이미지 칸, 하단 충돌 사각형 1개).

## 기존 가구 편집

1. Godot FileSystem에서 `checkout_counter.tscn` 또는 `product_shelf.tscn`을 연다.
2. 씬 트리에서 `Visual`을 선택하고 TileMap 하단 편집기에서 이미지 타일을 칠하거나 지운다.
3. 충돌은 루트 가구 아래의 `CollisionShape2D`를 선택해 크기와 위치를 수정하거나, 새 CollisionShape2D/CollisionPolygon2D를 루트 바로 아래에 추가한다. TileMapLayer 자체의 충돌은 꺼져 있으므로 이미지 칸과 충돌 범위를 각각 편집할 수 있다.
4. `test1.tscn`의 `FurnitureObjects` 자식들은 독립적인 가구 인스턴스이며, 위치를 각각 변경할 수 있다.

새 가구는 `furniture.tscn`에서 상속 씬으로 만들고 같은 방식으로 Visual 타일과 충돌 노드를 추가한 뒤 맵에 인스턴스하면 된다. 다른 타일셋을 사용하려면 Visual의 Tile Set 리소스를 변경한다.

## 반투명 및 그리기 순서

- 플레이어와 NPC는 `furniture_actor` 그룹에 속하고, `FurnitureFoot` Marker2D는 발 위치를 나타낸다.
- 매 물리 프레임에서 가구는 해당 발 위치가 타일 이미지 영역(기본 아틀라스 타일의 투명 외곽 여백 제외)에 있으며 자기 충돌 범위 안이 아닌지 확인한다.
- 한 명이라도 해당 영역에 있으면 Visual이 위에 그려지고 알파값이 0.5가 된다. 모두 벗어나면 원래 알파 및 Z Index로 돌아간다. 충돌 자체는 유지된다.
- 가구 인스펙터의 `Occluded Alpha`와 `Foreground Z Index`를 변경할 수 있다. 다른 캐릭터를 추가하는 경우 CharacterBody2D에 같은 그룹과 발 위치의 FurnitureFoot를 추가한다.
- 표준 16×16 아틀라스 셀이 아닌 대체/변형 타일에는 셀 전체 영역을 사용한다. 실행 중 Visual 타일을 변경했다면 `refresh_visual_bounds()`를 호출한다.

## test1 적용 내역

- 계산대 1개와 진열대 9개: 원래 위치 및 타일 좌표를 보존했다.
- 벽 표지판 2칸은 기존 FurnitureLayer에 유지했다.
- 충돌 높이/폭은 원본 픽셀 이미지 기준으로 설정한 초기값이며, 필요하면 위 방법으로 수정할 수 있다.
- `test1.tscn`을 F6으로 실행하고 WASD로 진열대 뒤와 앞을 이동해 확인한다. 현재 NPC 자체에 이동 AI를 추가하지는 않았다.

## 테스트

```sh
godot --headless --path . --script res://tests/furniture_test.gd
```

가구 10개 배치, 타일 63칸 보존, 계산대 및 진열대 충돌, 플레이어 및 NPC의 반투명/복원, 투명 여백 제외를 테스트한다.
