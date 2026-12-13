# گردش‌کار Git در PULSAR

**نسخه مرجع:** [PULSAR Git Workflow](../../GIT-WORKFLOW.md)  
**Branch کاری:** feature/colony-deterministic-guidance  
**مسیر محلی متداول:** /Users/pc012/Documents/projects/Pulsar

## ۱. ارسال تغییرات (PUSH)
~~~bash
cd /Users/pc012/Documents/projects/Pulsar
git branch --show-current
git status --short
git add -A
git diff --cached --check
git diff --cached --stat
git status --short
~~~

پیش از Commit فایل‌های Stage‌شده را بررسی کنید. Secret، فایل محیطی، دیتابیس محلی، خروجی Build یا تغییر نامرتبط نباید Commit شود.

~~~bash
if ! git diff --cached --quiet; then
    git commit -m "Update PULSAR"
fi
git push origin feature/colony-deterministic-guidance
git status
~~~

اگر تغییر مستقیماً در GitHub Commit شده است، پیش از Push محلی ابتدا PULL کنید.

## ۲. دریافت تغییرات (PULL)
~~~bash
cd /Users/pc012/Documents/projects/Pulsar
git branch --show-current
git status
git fetch origin
git pull --ff-only origin feature/colony-deterministic-guidance
git status
~~~

پیش از Pull، تغییر محلی را Commit یا Stash کنید. --ff-only مانع Merge Commit خودکار و ادغام تاریخچه‌های واگرا می‌شود.

## ۳. واگرایی Branchها
اگر Push با non-fast-forward رد شد، Push را تکرار نکنید. ابتدا Working Tree و تاریخچه را بررسی کنید:

~~~bash
git fetch origin
git log --oneline --graph --decorate --all -12
~~~

اگر Commitهای محلی و Remote هر دو معتبر و مستقل‌اند و Working Tree پاک است، پس از بررسی می‌توان Rebase کرد:

~~~bash
git pull --rebase origin feature/colony-deterministic-guidance
~~~

در صورت Conflict، فایل‌ها را اصلاح و Stage کنید و سپس:

~~~bash
git add <path>
git rebase --continue
~~~

برای لغو Rebase:

~~~bash
git rebase --abort
~~~

از git rebase --skip، git reset --hard و Force Push به‌عنوان راه‌حل عادی استفاده نکنید. اگر تاریخچه نامفهوم است، پیش از تغییر مخرب توقف کنید.

## منابع و مراجع
- Pro Git Book: https://git-scm.com/book/en/v2
- Git Documentation: https://git-scm.com/docs
- GitHub Docs, About Git: https://docs.github.com/en/get-started/using-git/about-git
