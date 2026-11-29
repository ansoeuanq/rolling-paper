# 단 한 사람을 위한 편지

계정 없이 누구나 포스트잇을 붙이고 볼 수 있는 롤링페이퍼입니다.

- **1페이지**: 하얀 판에 포스트잇(1000자까지). 이 기기에서 붙인 포스트잇은 다시 고칠 수 있어요.
- **2페이지**: 관리자가 쓰는 긴 편지.
- **관리자**: 맨 아래 "관리자"에서 비밀번호를 넣으면 편지 쓰기, 포스트잇 떼기, 링크 복사, 보관용 파일 저장을 할 수 있어요.

## 구성

| 파일 | 역할 |
| --- | --- |
| `index.html` | 화면 (GitHub Pages에서 제공) |
| `config.js` | Supabase 주소와 공개 키 (공개해도 되는 값만) |
| `supabase/setup.sql` | 데이터베이스 표, 권한 규칙, 관리자 비밀번호 |

글은 Supabase 무료 데이터베이스에 저장됩니다. 누구나 읽을 수 있고, 쓰기는 정해 둔 함수로만 됩니다.
관리자 비밀번호는 Supabase 안에 bcrypt 해시로만 저장되고 이 저장소에는 들어가지 않습니다.

## 설치

1. [Supabase](https://supabase.com)에서 새 프로젝트를 만듭니다.
2. **SQL Editor**에 `supabase/setup.sql` 전체를 붙여 넣고, 맨 아래 `여기에-긴-비밀번호`를 나만 아는 12자 이상 비밀번호로 바꾼 뒤 **Run**.
3. **Project Settings > API**(또는 API Keys)에서 Project URL과 `anon`(또는 `publishable`) 키를 `config.js`에 넣습니다.
   `service_role` / `secret` 키는 절대 넣지 마세요.
4. GitHub 저장소 **Settings > Pages**에서 `main` 브랜치의 `/ (root)`를 게시합니다.
