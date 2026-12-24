# DailyAtelier 개발 계획

> [!IMPORTANT]
> `PLAN.md`는 현재 승인된 작업 계획을 관리한다.
>
> 작업 완료 후 핵심 구현·검증 결과를 `PLAN_DONE.md`에 기록한 다음 해당 계획을 `PLAN.md`에서 제거한다.
>
> 현재 범위에 포함되지 않은 미완료·후속 작업은 `BACKLOG.md`에서 관리한다.
>
> 새 계획이나 범위 변경은 사용자 승인 후 반영한다.

## 통합 마이페이지 React 구현

> 상태: 구현 승인 대기. 확정 정적 시안의 정보 구조와 기존 기능을 결합하되, 정적 시안·기존 route·권한 계약은 변경하지 않는다.

### 목표와 범위

- 확정 정적 시안 `design-prototypes/mypage-unified-menu-refined/`의 구매·판매 통합 정보 구조와 반응형 레이아웃을 `/mypage`에 적용한다.
- 일반 구매자는 구매 활동만, 작가는 판매 관리 기본 진입과 구매 활동 전환을 제공한다.
- 기존 Header, `PrivateRoute`/`ArtistRoute`, 개별 기능 route 및 주문 상세 동작을 보존한다.
- React·프런트 테스트가 주 변경 후보이며, 판매 긴급 업무와 대표 입찰에 한해 선택적 API query를 최소 추가한다. DB migration은 포함하지 않는다.

### 보존할 기존 계약

| 정적 메뉴/CTA | 유지할 기존 경로 또는 동작 |
| --- | --- |
| 입찰 현황 / 다시 입찰 | `/mypage/bid-status`, `/auction/:artId` |
| 낙찰 작품 | `/mypage/successful-bid` |
| 구매 주문 / 결제 대기 | `/mypage/order-status`, 대상 주문은 `?orderId=:id` |
| 찜한 작품 / 작성한 리뷰 / 문의 / 프로필 | `/mypage/likes`, `/mypage/my-review`, `/mypage/inquiry`, `/mypage/profile-edit` |
| 포인트·입찰 예치 포인트 | `/charge` 및 기존 포인트 내역 진입 동선 |
| 작품 등록 / 관리 / 판매 주문 / 판매 작품 리뷰 | `/upload`, `/mypage/manage-arts`, `/mypage/sales-orders`, `/mypage/artist-review` |
| 배송 준비·발송·환불 판단 | 기존 `SalesOrders`의 상태 전이·상세 UI를 재사용 |

`사용 가능 포인트`와 `입찰 예치 포인트` 명칭은 기존 프로필의 `availablePoint`, `heldPoint`를 그대로 사용한다. `예치금`으로 통합하거나 금전 잔액처럼 표시하지 않는다.

### 구현 단계

1. **통합 셸과 권한별 탐색**
   - 현재 `/mypage`의 sidebar 기반 허브를 시안의 제목·자산 요약·탭·메뉴 구조로 교체한다.
   - 작가만 `판매 관리 / 구매 활동` 탭을 보며 기본값은 판매 관리다. 일반 구매자는 탭과 판매 메뉴·판매 데이터 요청을 렌더·마운트하지 않고 구매 활동만 표시한다.
   - 메뉴는 위 표의 기존 route를 `Link`로 연결한다. 모바일은 시안의 2열 구매 6개·판매 4개와 공통 메뉴 구분을 유지한다.

2. **구매 활동 요약과 결제 우선순위**
   - 프로필 1회 조회로 제목과 `availablePoint`/`heldPoint`를 표시한다. 통합 홈은 전체 페이지 순회 helper를 사용하지 않고 대표 항목만 작은 페이지 크기로 조회한다.
   - 대표 입찰은 새 선택 query `state=ACTIVE&page=0&size=1`로 조회한다. DB에서 진행 중 작품만 먼저 좁히고 기존 `max(bidTime) DESC, artId DESC` 순서를 유지한다. `totalElements === 0`일 때만 진행 중 입찰 0건으로 표시한다.
   - 대표 진행 작품은 기존 `getMyArts({ state: 'ACTIVE', page: 0, size: 2 })`를 사용한다. 현재 `artId DESC`는 가장 최근 등록된 진행 작품 선정 기준이며, `totalElements === 0`일 때만 0건이다.
   - 결제 대기는 `getBuyerOrders({ status: 'PAYMENT_PENDING', page: 0, size: 1 })`로 확인하고 없으면 안내를 렌더하지 않는다. `shippingAddressConfirmed`가 거짓이면 `배송지 입력하기`, 참이면 `결제하기`를 표시하고, 모두 `/mypage/order-status?orderId=:id`의 기존 상세 흐름으로 연결한다. 로딩·오류에는 추측 CTA를 표시하지 않는다.
   - 최근 활동은 통합 API 없이 입찰·주문·문의의 제한된 페이지 0 후보에서 실제 시각(`lastBidTime`, `createdAt`, `answeredAt ?? createdAt`)이 있는 항목만 합쳐 내림차순으로 정렬한 상위 2행이다. 전역 전체 시간순 feed로 표현하지 않으며, 출처와 기존 상세 목적지를 분명히 한다.

3. **판매 관리 요약과 긴급 업무**
   - 작가 프로필과 `getMyArts` 첫 페이지로 소개·진행 작품을 표시하고, 판매 리뷰는 기존 `getArtistReviews` 첫 페이지 요약과 기존 전체 route를 사용한다.
   - 배송 준비는 기존 `status=PAID&priority=OLDEST_WAITING`으로 `paidAt ASC, orderId ASC` 정렬과 전체 건수를 표시한다.
   - 환불 요청은 선택적 `refundRequestStatus=REQUESTED&priority=OLDEST_WAITING`으로 `refundRequestedAt ASC, orderId ASC` 정렬과 전체 건수를 표시한다. `paidAt`, `refundRequestedAt`은 주문 상태 전이 시각으로 저장되어 별도 migration이 필요 없다.
   - 기본 판매 주문 목록의 `createdAt DESC`는 유지한다. 긴급 `priority`는 홈과 긴급 업무용 전체 보기에서만 사용한다.
   - 긴급 카드의 전체 보기는 각각 `/mypage/sales-orders?status=PAID&priority=OLDEST_WAITING`, `/mypage/sales-orders?refundRequestStatus=REQUESTED&priority=OLDEST_WAITING`로 연결한다. 카드 자체에는 `orderId=:id`를 더한다.
   - `SalesOrders`는 `?orderId=:id` 진입 시 현재 목록 페이지와 무관하게 `getSellerOrder(orderId)`를 직접 조회해 대상 상세를 자동으로 연다. 대상이 목록 첫 페이지에 없어도 주문 맥락·환불 사유·판단 버튼을 보장한다.

4. **반응형·상태 처리와 탭 복귀**
   - 1440px 가로 탐색, 390px 2열 메뉴와 결제 우선순위를 적용한다. 긴 작품명·보조 정보는 CTA와 같은 행을 강제하지 않는다.
   - 빈 데이터에는 예시 작품명·금액을 남기지 않고 역할별 빈 상태를 표시한다. 다수 데이터는 요약과 전체 보기로 기존 전용 화면에 위임한다.
   - 기존 `createLatestRequest`/`AbortSignal` 패턴으로 탭 전환·unmount 뒤 오래된 응답이 화면을 덮지 않게 한다. 전역 상태·새 캐시는 도입하지 않는다.
   - 작가 탭은 `/mypage?view=sell|buy`를 단일 상태 원천으로 사용한다. 기본값은 판매 관리이고, 탭 클릭은 browser history에 남겨 뒤로 가기·앞으로 가기에서 직전 탭으로 복귀한다. 일반 구매자는 query와 무관하게 구매 활동만 표시한다.

5. **변경 대상과 검증**
   - 변경 후보: `frontend/src/pages/MyPage/MyPage.jsx`, `MyPage.module.css`, 필요한 작은 표시 전용 컴포넌트, `SalesOrders.jsx`, `orderApi.js`, `userApi.js`, 판매 주문·입찰 controller/service/repository 및 API 계약 테스트, `MyPage.test.jsx`와 판매 주문 딥링크 회귀 테스트. `App.jsx`, Header, Flyway, 기존 route 이름은 바꾸지 않는다.
   - 컴포넌트 테스트: 권한별 UI·요청, 작가 기본 탭·history 복귀, 메뉴 목적지, 결제 대기·배송지 상태 CTA, 대표 항목 0건 기준, 최근 활동 2행, 로딩·오류·긴 제목을 확인한다.
   - 판매 주문 API·화면 테스트: 환불 필터, 긴급 정렬·페이지네이션, 기본 정렬 불변, 필터된 전체 목록, 목록 밖 `?orderId=` 상세를 확인한다. 입찰 API·화면 테스트: `state=ACTIVE`가 종료 작품을 제외하고 정확한 0건 판단에 쓰이는지 확인한다.
   - 자동 검증: `npm run test:component`, `npm run lint`, `npm run build` 및 기존 주문·입찰·리뷰·작품 관리·권한 route 회귀. 브라우저 QA는 구매자·작가의 1440px/390px, 결제 대기 유무, `PAYMENT_PENDING`·`PAID`·`PREPARING`·환불 요청, 빈·다수 데이터, 긴 제목과 메뉴 목적지를 읽기 중심으로 확인한다. 실제 상태 변경은 승인된 테스트 환경·방법에서만 수행한다.

### 완료 기준

- 일반 구매자에게 판매 탐색·요청이 없고, 작가에게 판매 기본 진입과 구매 전환이 있다.
- 기존 메뉴·CTA가 실제 route 또는 기존 상세 흐름으로 연결되며, 결제 대기 CTA의 문구와 다음 행동이 일치한다.
- 결제 대기 0건은 안내와 빈 여백 없이 사라지고, 상태별 CTA는 `availableActions` 및 배송지 확정 상태를 벗어나지 않는다.
- 1440px·390px에서 승인 시안의 우선순위·메뉴 구조를 유지하며, 기존 전용 기능 화면과 권한 검사가 회귀하지 않는다.

---

## 공개 데모 인프라 전환 (TiDB Cloud Starter + Render)

> 상태: 1·2단계 구현 및 검증 승인. 기존 MySQL 8 기준 도메인·테스트·포트폴리오 계약을 훼손하지 않으면서, 만료된 Aiven MySQL과 일일 정지가 발생하는 Cloudtype 백엔드를 TiDB Cloud Starter + Render 무료 환경으로 전환한다.

### 목표와 범위

- 공개 데모 DB를 **TiDB Cloud Starter**(무료 영구 티어, AWS Singapore)로, 백엔드를 **Render Web Service**(무료 Docker 런타임, Singapore)로 전환한다.
- 프론트엔드는 기존 **Cloudflare Workers Static Assets**(`dailyatelier-frontend.canflerang.workers.dev`)를 유지하고, 백엔드 URL 전환 시점에 `VITE_API_BASE_URL`만 갱신해 재배포한다.
- 기존 로컬 개발·GitHub Actions CI의 **순정 MySQL 8 계약**(`SKIP LOCKED`, `innodb_lock_wait_timeout`, 기존 Flyway `V1`~`V12` 체크섬, MySQL 통합 테스트)은 그대로 보존한다.
- 실제 비밀값(DB 비밀번호, JWT 서명 키, Cloudinary 키)은 저장소에 기록하지 않고 `_local/` 참조 파일과 Render 환경변수에만 등록한다.

### 보존할 기존 계약

- 공개 데모 안전 경계(`DAILYATELIER_PUBLIC_DEMO_ENABLED=true`): 신규 작가 가입 차단(`403 PUBLIC_DEMO_ARTIST_REGISTRATION_DISABLED`), 허용 계정 외 업로드 차단, 공개 계정 정보·기존 전시 작품 보호, 관리형 체험 경매(`MANAGED`) 3건 유지·일일 보충 계약을 그대로 유지한다.
- 공개 체험 계정(`demo-buyer-bid-qa`, `demo-artist-aria`)만 공개 비밀번호로 로그인 가능해야 하며, 비공개 시드 계정과 관리자(`demo-admin-inquiry-qa`)는 랜덤 비공개 비밀번호 해시로 보호한다.
- 기존 공개 헬스체크(`GET /api/health`)와 공통 오류 응답(`ApiErrorResponseDto`) 형식은 변경하지 않는다.

### 구현 및 전환 단계

1. **TiDB 호환성 확인 및 최소 코드·설정 보완**
   - `backend/build.gradle`: Spring Boot 3.5.11 관리 버전(`org.flywaydb:flyway-mysql:11.7.2`)은 Maven Central에 별도 `flyway-database-tidb:11.7.2` 아티팩트가 없으므로 기존 `flyway-mysql` + `mysql-connector-j`로 TiDB 호환성을 검증한다.
   - `CloudinaryCleanupRepository` / `CloudinaryCleanupTransactionService` / `CloudinaryCleanupProperties`: 기본값(`skip-locked=true`)에서는 기존 MySQL 8 `FOR UPDATE SKIP LOCKED` 쿼리를 그대로 유지하고, TiDB 배포 환경(`CLOUDINARY_CLEANUP_SKIP_LOCKED=false`)에서만 `SKIP LOCKED`를 제외한 `FOR UPDATE` 잠금 조회를 사용하도록 분기한다.
   - `BidLockTimeoutExecutor`: MySQL JDBC 드라이버로 TiDB 접속 시 `getDatabaseProductName()`이 `"MySQL"`을 반환할 수 있으므로, `getDatabaseProductVersion()`의 `TiDB` 포함 여부(대소문자 무시)까지 함께 판별해 순정 MySQL에서만 세션 `innodb_lock_wait_timeout` 변경·복원을 수행하도록 안전 가드를 구성한다.
   - Flyway 스키마 호환: 기존 `classpath:db/migration`(`V1`~`V12`)은 절대 수정하지 않는다. 격리된 빈 TiDB 스키마에서 `V1`~`V12` 적용과 Hibernate `ddl-auto=validate` 통과 여부를 먼저 확인하고, TiDB 다중 DDL 제약(`V6`·`V8`·`V9` 등)이 발생할 경우에만 배포 전용 `classpath:db/migration-tidb` 분리 경로를 사용한다.
   - 1단계 완료 조건으로 로컬 순정 MySQL 8 기준 `./gradlew.bat test` 전체 회귀 통과를 확인한다.

2. **Render Docker 배포 구성 (512MB 메모리·커넥션·TLS 최적화)**
   - `backend/src/main/resources/application.properties`: `server.port=${PORT:8080}`과 HikariCP 풀·유휴 연결 설정(`maximum-pool-size`, `minimum-idle`, `max-lifetime`)을 환경변수 바인딩 가능하게 명시한다(로컬 기본값은 기존 MySQL 기준 유지).
   - `backend/Dockerfile` 및 `backend/.dockerignore` 추가: JDK 17 멀티스테이지 빌드로 실행 JAR만 JRE 17 이미지에 담고, 512MB 컨테이너 OOM(Exit 137) 방지를 위해 기본 `JAVA_TOOL_OPTIONS`를 `-Xms128m -Xmx256m -XX:MaxMetaspaceSize=112m -XX:+UseSerialGC`로 낮춰 적용한다.
   - TiDB 유휴 커넥션 끊김 및 무료 연결 수 제한 대비를 위해 Docker/Render 런타임 기본 HikariCP 설정으로 `SPRING_DATASOURCE_HIKARI_MAXIMUM_POOL_SIZE=5`, `SPRING_DATASOURCE_HIKARI_MINIMUM_IDLE=1`, `SPRING_DATASOURCE_HIKARI_MAX_LIFETIME=300000`(5분)을 반영한다.
   - Dockerfile의 JRE 런타임 이미지에 TiDB Cloud TLS(`sslMode=VERIFY_IDENTITY`) 검증용 시스템 `ca-certificates` 및 Java `cacerts`(ISRG Root X1 포함)가 포함되어 있는지 확인한다.

3. **TiDB 공개 데모 스키마 생성 및 로컬 1회 시드 데이터 복구 (별도 실행 승인 후 수행)**
   - Render 환경변수를 켰다 끄는 방식 대신, 승인 후 로컬에서 TiDB TLS 주소(`sslMode=VERIFY_IDENTITY`)로 1회 실행해 시딩과 검증을 수행한다.
   - 최초 1회 시딩 시 비공개 계정·관리자 비밀번호를 랜덤 값으로 주입해 `local-demo` fixture를 생성한 뒤, 공개 체험 계정 2개(`demo-buyer-bid-qa`, `demo-artist-aria`)만 `README.md` 안내 비밀번호와 일치시키고 로컬/Render 모두 `DAILYATELIER_LOCAL_DEMO_ENABLED=false`를 유지한다.
   - 공개 데모 유지보수(`DAILYATELIER_PUBLIC_DEMO_MAINTENANCE_ENABLED=true`) 기동으로 관리형 체험 경매(`MANAGED`) 3건 생성과 원장 정합성을 확인한다.

4. **Render 배포, 프론트 전환 및 상시 응답 설정**
   - 계획 문서 커밋과 기능 변경 커밋을 분리해 반영한 뒤, Render(Singapore 리전, Free Docker Web Service)에 백엔드를 배포하고 DB·JWT·Cloudinary·CORS·공개 데모·HikariCP 환경변수 및 `TZ=Asia/Seoul`, `SPRING_JPA_SHOW_SQL=false`, `CLOUDINARY_CLEANUP_SKIP_LOCKED=false`를 설정한다.
   - `_local/dailyatelier-public-demo-qa.ps1`의 대상 API 주소를 새 Render URL로 갱신해 공개 데모 보안 QA(비허용 작가 서명 차단, 신규 작가 가입 `403`, 허용 작가·구매자 로그인)를 통과시킨다.
   - 검증 완료 후 프론트엔드를 새 `VITE_API_BASE_URL`로 빌드해 Cloudflare Workers에 재배포하고, UptimeRobot(10분 주기 `GET /api/health`)을 연결해 슬립 없는 응답과 브라우저 실제 동작을 최종 확인한다.

### 검증 및 완료 기준

- 로컬 순정 MySQL 8 기준 백엔드 전체 테스트(`./gradlew.bat test`)가 회귀 없이 통과하고 기존 MySQL 8 Flyway 파일(`V1`~`V12`)이 변경되지 않는다.
- 빈 TiDB 스키마에서 TLS(`sslMode=VERIFY_IDENTITY`) 연결, Flyway 마이그레이션 적용, Hibernate `ddl-auto=validate`, 재기동 시 추가 마이그레이션 0건이 확인된다.
- Render 배포 URL에서 `GET /api/health` 200 응답, 공개 데모 보안 QA 통과, Cloudflare 공개 데모 화면에서의 목록 조회·로그인·포인트 충전·체험 경매 입찰·작가 작품 등록 흐름이 정상 동작한다.
