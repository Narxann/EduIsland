# Багаар ажиллах дүрэм

## Хэн юуг хариуцах вэ
| Хүн | Үндсэн хавтас | Branch |
|---|---|---|
| Нараа (архитектур, backend, ML) | `backend/`, `ml/`, `supabase/`, `game/autoload/`, `teacher-web/` | `feat/...` |
| Гишүүн 1: Математик | `game/content/math/`, математикийн арлын art | `content/math` |
| Гишүүн 2: Физик | `game/content/physics/`, физикийн арлын art | `content/physics` |
| Гишүүн 3: Мэдээлэл зүй | `game/content/informatics/` | `content/informatics` |
| Гишүүн 4: Хими | `game/content/chemistry/` | `content/chemistry` |

## Дүрэм
1. `main` руу шууд push хийхгүй. Branch дээр ажиллаад Pull Request нээнэ.
2. PR-ийг дор хаяж 1 хүн шалгаж зөвшөөрнө. CI ногоон байх ёстой.
3. **Нууц зүйлсийг хэзээ ч commit хийхгүй.** `.env`, `kaggle.json`, API key, Supabase service key энэ дүрэмд хамаарна.
4. Кодын comment-ыг латин үсгээр монголоор бичнэ.
5. AI хэрэгсэл ашигласан бол PR-ийн тайлбарт бичнэ. Ашигласан кодоо өөрөө тайлбарлаж чаддаг байх ёстой.
6. Том файл (датасет, `.joblib`, `.apk`) repo-д оруулахгүй. Эдгээрийг Google Drive-д хадгална.

## Commit мессеж
`[хэсэг] юу хийсэн` гэсэн хэлбэртэй бичнэ. Жишээ нь `[physics] 2-р бүлгийн 1-2 өрөө нэмэв`, `[backend] /sync давхардал засав`.
