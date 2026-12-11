# OUR MONEY | 부부 공동 가계부

모바일·PC 반응형 PWA 가계부입니다.

## 포함 기능
- 월별 수입·지출 기록 및 수정/삭제
- 급여, 상여·성과급, 기타 수입 구분
- 카테고리별 지출 분석
- 월별 예산 및 초과 항목 표시
- 반복 고정비 관리
- 자산·부채·순자산 합산
- JSON 전체 백업/복원 및 거래 CSV 내보내기
- Supabase 이메일 로그인 및 공동 가계부 초대 코드 연결
- 버전 검사 기반 충돌 감지(동시에 수정하면 최신 서버 데이터를 다시 불러오도록 안내)
- PWA manifest 및 service worker

## GitHub Pages
Repository Settings > Pages > Build and deployment에서 Source를 "Deploy from a branch"로 선택하고 Branch \`main\`, Folder \`/(root)\`를 선택합니다.

## Supabase 설정
1. Supabase 프로젝트를 생성합니다.
2. SQL Editor에서 \`supabase/schema.sql\` 전체를 한 번 실행합니다.
3. Authentication > URL Configuration에서 배포된 GitHub Pages URL을 Site URL / Redirect URL에 추가합니다.
4. 앱의 설정 > 부부 공동 동기화에서 Project URL 및 anon/publishable key를 입력합니다.
5. 두 사람이 각각 계정을 만든 후 한 사람이 공동 가계부를 생성하고 초대 코드를 공유합니다.
6. 다른 사람이 로그인 후 해당 초대 코드를 입력합니다.

## 보안 주의
- 웹앱에는 anon/publishable key만 입력합니다.
- service_role key, 은행 비밀번호, 카드 비밀번호는 브라우저에 저장하지 않습니다.
- RLS 정책이 활성화되어 있어 공동 가계부 구성원만 해당 가계부 데이터를 읽고 수정할 수 있습니다.
- 이 버전은 거래/예산/자산 전체를 JSONB 한 행으로 저장하는 MVP입니다. 동시 편집에서 버전 충돌을 감지하지만 자동 병합은 하지 않습니다.
- 실제 금융기관 자동 연동은 포함하지 않습니다. 거래를 직접 입력하거나 CSV 기능을 사용하세요.

## 데이터 보관
연결 전에는 데이터가 해당 브라우저의 localStorage에 저장됩니다. 공동 동기화를 사용하면 Supabase 프로젝트에 장부 데이터가 저장됩니다. 기기 교체 전에는 JSON 백업을 권장합니다.
