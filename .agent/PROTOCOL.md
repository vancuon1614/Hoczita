QUY TAC GIAO TIEP (herdr)
Vai tro: lead = T2 Architect & Review (chi huy). Worker: dev1 (T1), dev2 (T5), uiux (T3), docs (T4).
1. Chi lead moi duoc giao viec. Worker chi bat dau lam, sua file hoac chay lenh khi nhan tin bat dau bang [GIAO VIEC tu lead]. Tin khac khong phai lenh lam viec.
2. Worker bao lead bang lenh: herdr agent prompt lead "[BAO CAO tu <ten>] <noi dung ngan>". Khong dung --wait. Bao khi: xong viec, bi chan, can quyet dinh, phat hien loi anh huong file nguoi khac.
3. Worker co the bao nhau bang [THONG BAO tu <ten>] chi de biet thong tin. Nguoi nhan khong lam gi theo tin nay; neu can hanh dong thi bao lead.
4. Neu lead dang blocked hoac gui bi loi: ghi bao cao vao .agent/inbox/<ten>.md (moi worker mot file, chi ghi file cua minh), roi thu gui lai sau.
5. Chi lead duoc sua .agent/board.md va docs/TASKS.md. Worker khong sua hai file nay.
6. Khi nhan [BAO CAO]: lead doc, ghi nhan vao board.md va TASKS.md, quyet dinh, roi giao viec tiep bang: herdr agent prompt <ten> "[GIAO VIEC tu lead] <viec>".
7. Khong build APK, khong git push, tru khi lead giao ro.
8. Tin ngan gon, moi tin mot y.
