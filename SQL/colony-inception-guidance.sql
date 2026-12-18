-- Colony Inception guidance for Table 1 rows 1 and 2.
-- Change Date: 2026-12-18 (Asia/Baku)
-- In collaboration with GPT4 Chat Assistant: Bahram
-- Scope: Update only bilingual explanatory Markdown; structured Table 1 rule
-- columns and existing non-Inception guidance are not modified.

BEGIN;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pulsar.table_1 WHERE row_no = 1) THEN
        RAISE EXCEPTION 'Required Colony Table 1 row 1 is missing.';
    END IF;

    IF NOT EXISTS (SELECT 1 FROM pulsar.table_1 WHERE row_no = 2) THEN
        RAISE EXCEPTION 'Required Colony Table 1 row 2 is missing.';
    END IF;
END;
$$;

UPDATE pulsar.table_1
SET
    guidance_md = $guidance$
## Row 1 — Initialize the Project Product Backlog

### Purpose
This rule creates the root Product Backlog (PB) for the project. It establishes the container in which the project's Primary Use Cases and subsequent product work items will be recorded. Creating this record starts the Colony project workflow; it does **not** mean that the product vision or the Inception phase is complete.

The root record represents the project-wide Product Backlog, not an individual product module and not a Use Case. Keep its title as **Product Backlog**. Enter the actual product/system name separately in `c_pb_product`.

### Complete the newly created PB record
Open the PB Grid, select the root Product Backlog record returned by the Inception function, enter edit mode, complete the following fields, and save:

| Field | Requirement | What to enter |
|---|---|---|
| `c_pb_product` | Required | The agreed name of the software product or system. Do not enter a Use Case name here. |
| `c_pb_description` | Required | The product vision and broad scope: why the product is needed, its main goals, expected value, principal users/beneficiaries, and the business or operational boundaries. Mention important exclusions when known. |
| `c_pb_owner_id` | Optional until assigned | Select the Product Owner's existing PULSAR user account when the role and account are known. Do not type a display name or arbitrary UUID. |
| `c_pb_module` | Leave empty on the root record | This field is for backlog items belonging to a specific product module, not the project-wide root PB. |

### Fields managed by the system
Do not overwrite the following values while completing the root PB:

- `c_pb_title`: keep **Product Backlog**. The product name belongs in `c_pb_product`.
- `c_pb_code`: generated unique identifier.
- `c_pb_type`: keep `PRODUCT_BACKLOG`.
- `c_pb_status`: keep the Table 1 row 1 final state, `Ready`.
- Colony rule columns: preserve the values assigned from Table 1.
- `c_pb_priority`: the first-level priority in row 2 applies to Primary Use Cases, not automatically to this root PB record. Keep the existing default unless a project policy says otherwise.

Do not mark the root PB as Completed merely because it has been created. The Product Backlog is progressively populated during Inception.

### How to prepare the product description
Discuss the product with the project sponsor and relevant stakeholders. Capture, in plain language:

1. The business problem or opportunity that motivates the project.
2. The principal goals and expected benefits.
3. The main users, beneficiaries, or external parties.
4. The broad business processes and operational scope.
5. Known boundaries, assumptions, and exclusions.

Do not try to enumerate every Use Case in this root description. The next Colony rule identifies the limited set of high-value Primary Use Cases.

### Next action — Table 1, row 2
After the root PB information is saved, proceed to **Row 2 — Primary Use Case derivation**. Work with the Product Owner and representatives of the most important organizational units to identify their most important activities. Express each selected high-value user goal as a separate Primary Use Case and create one PB item for each.

The Inception function only creates the root Product Backlog record. It does not create Primary Use Case records automatically.

### Methodology reference
- Colony paper, Section 6.1: Product Backlog Planning in the Inception Phase.
- Colony Table 1, row 1: Colony Inception / Start / Product Backlog / PB / Ready.
- Colony Table 1, row 2: Deriving Usecase / Request / Usecase / PB.
$guidance$,
    guidance_md_fa = $guidance_fa$
## سطر ۱ — ایجاد و آماده‌سازی Product Backlog پروژه

### هدف
این قاعده، رکورد ریشه‌ی **Product Backlog (PB)** پروژه را ایجاد می‌کند. این رکورد محفظه اصلی ثبت Primary Use Caseهای پروژه و سایر اقلام کاری محصول است. ایجاد این رکورد به معنی آغاز گردش کار Colony است؛ اما به معنی تکمیل چشم‌انداز محصول یا پایان مرحله Inception نیست.

رکورد ریشه نماینده کل Product Backlog پروژه است؛ نه یک ماژول مستقل و نه یک Use Case. عنوان آن باید **Product Backlog** باقی بماند. نام واقعی محصول یا سیستم را جداگانه در فیلد `c_pb_product` وارد کنید.

### تکمیل رکورد جدید PB
در PB Grid، رکورد ریشه Product Backlog را که تابع Inception برگردانده است انتخاب کنید، وارد حالت ویرایش شوید، فیلدهای زیر را تکمیل و رکورد را ذخیره کنید:

| فیلد | الزام | چه چیزی وارد شود؟ |
|---|---|---|
| `c_pb_product` | ضروری | نام مورد توافق محصول یا سیستم نرم‌افزاری. نام یک Use Case را در این فیلد وارد نکنید. |
| `c_pb_description` | ضروری | چشم‌انداز و محدوده کلی محصول: علت نیاز به محصول، اهداف اصلی، ارزش مورد انتظار، کاربران یا بهره‌مندان اصلی و مرزهای کسب‌وکاری/عملیاتی. موارد خارج از محدوده را نیز در صورت مشخص‌بودن بنویسید. |
| `c_pb_owner_id` | تا زمان تعیین مالک، اختیاری | اگر Product Owner مشخص شده و حساب کاربری PULSAR دارد، حساب او را از انتخاب‌گر کاربران انتخاب کنید. نام نمایشی یا UUID دلخواه را به‌صورت متن وارد نکنید. |
| `c_pb_module` | برای رکورد ریشه خالی بماند | این فیلد برای آیتم‌هایی است که به یک ماژول مشخص تعلق دارند، نه رکورد ریشه کل PB پروژه. |

### فیلدهایی که سیستم مدیریت می‌کند
هنگام تکمیل رکورد ریشه، مقادیر زیر را تغییر ندهید:

- `c_pb_title`: عنوان **Product Backlog** را حفظ کنید. نام محصول در `c_pb_product` قرار می‌گیرد.
- `c_pb_code`: شناسه یکتایی است که سیستم تولید می‌کند.
- `c_pb_type`: مقدار `PRODUCT_BACKLOG` را حفظ کنید.
- `c_pb_status`: وضعیت نهایی سطر ۱ جدول، یعنی `Ready`، باید حفظ شود.
- ستون‌های مربوط به قواعد Colony: مقادیری که از Table 1 ثبت شده‌اند نباید بازنویسی شوند.
- `c_pb_priority`: اولویت سطح اول در سطر ۲ مربوط به Primary Use Caseها است و خودبه‌خود به معنی تغییر اولویت رکورد ریشه PB نیست. مقدار پیش‌فرض را حفظ کنید، مگر آنکه سیاست مشخص پروژه چیز دیگری تعیین کرده باشد.

صرف ایجاد رکورد به معنی تکمیل Product Backlog نیست؛ این فهرست در طول Inception به‌تدریج تکمیل می‌شود.

### چگونه شرح محصول را تهیه کنیم؟
با حامی پروژه و ذی‌نفعان مرتبط گفتگو کنید و موارد زیر را با زبان روشن و ساده ثبت کنید:

۱. مسئله یا فرصت کسب‌وکاری که انگیزه اجرای پروژه است.
۲. اهداف اصلی و منافع مورد انتظار.
۳. کاربران، بهره‌مندان یا طرف‌های بیرونی اصلی.
۴. فرایندهای کسب‌وکار و محدوده کلی عملیات.
۵. مرزها، فرضیات و موارد خارج از محدوده که تاکنون مشخص شده‌اند.

در این شرح ریشه‌ای تلاش نکنید تمام Use Caseها را فهرست کنید. قاعده بعدی Colony مجموعه محدودی از Primary Use Caseهای باارزش را شناسایی می‌کند.

### اقدام بعدی — سطر ۲ جدول
پس از تکمیل و ذخیره اطلاعات ریشه PB، به **سطر ۲ — استخراج Primary Use Case** بروید. با همکاری Product Owner و نمایندگان مهم‌ترین واحدهای سازمانی، فعالیت‌های کلیدی آن‌ها را شناسایی کنید. هر هدف باارزش کاربر را به‌صورت یک Primary Use Case مستقل تعریف کرده و برای هر مورد منتخب، یک آیتم جداگانه در PB ایجاد کنید.

تابع Inception فقط رکورد ریشه Product Backlog را ایجاد می‌کند و Primary Use Caseها را به‌صورت خودکار نمی‌سازد.

### مرجع متدولوژی
- مقاله Colony، بخش 6.1: برنامه‌ریزی Product Backlog در مرحله Inception.
- سطر ۱ Table 1: Colony Inception / Start / Product Backlog / PB / Ready.
- سطر ۲ Table 1: Deriving Usecase / Request / Usecase / PB.
$guidance_fa$;

UPDATE pulsar.table_1
SET
    guidance_md = $guidance$
## Row 2 — Derive Primary Use Cases

### Purpose
Row 2 begins the substantive Product Backlog planning work of Inception. The team collaborates with the Product Owner (PO) to identify a small, high-value set of **Primary Use Cases (PUCs)**. These are selected from the most important activities of the most important organizational units and represent the first-level capabilities that give the product its initial direction.

### Identify candidate Primary Use Cases
1. Meet with the PO and representatives of the most important organizational units.
2. Identify the units that are most critical to the product's purpose.
3. Ask what the most important activities of each unit are.
4. Express each selected activity as a user goal that the proposed system should support.
5. Check that the goal is valuable, understandable, and sufficiently distinct to be modeled as a Use Case.
6. Keep the initial PUC set deliberately limited. The PUCs share the first-level priority defined by Colony.

A Primary Use Case describes a goal or capability, not a screen, database table, technical component, or implementation task.

### Create one PB item for each PUC
For each accepted PUC, create a separate Use Case item in the project PB. Give it a short goal-oriented title and record a concise user story in the language of the PO or user. A useful user-story form is:

> As a [role], I want to [achieve a goal], so that [business value].

Add relevant existing forms, documents, calculation formulas, or examples to the item's description/attachments when they clarify the current business practice. Do not invent missing business rules; record open questions for follow-up.

The PUC items are distinct from the root Product Backlog record created by row 1.

### Priority and estimation
All selected PUCs receive the first-level priority according to the Colony method. The team should collaborate with the PO when ordering or validating their relative business importance. Estimate effort with the development team using the project's agreed estimation practice. Do not fabricate estimates merely to make the item appear complete.

### Why this matters
Keeping the initial PB focused on a limited number of high-value PUCs reduces early complexity. These PUCs provide the initial product vision and a basis for subsequent automated planning. Through later Request and Invitation reactions, related Use Cases are discovered and the connected Use Case Colony progressively expands toward the complete system.

### Example from the paper
Section 7.3.1 describes an advertisement management environment. The team identifies important organizational units and their key activities, then derives Primary Use Cases such as contract management and order registration. The example illustrates that a PUC is grounded in an important user/business goal.

### Methodology reference
- Colony paper, Section 6.1: Product Backlog Planning in the Inception Phase.
- Colony paper, Section 7.3.1: Inception phase — Real Sample.
- Colony Table 1, row 2: PB / Insert / Usecase / Request / Deriving Usecase.
$guidance$,
    guidance_md_fa = $guidance_fa$
## سطر ۲ — استخراج Primary Use Caseها

### هدف
سطر ۲، فعالیت اصلی برنامه‌ریزی Product Backlog در مرحله Inception را آغاز می‌کند. تیم با همکاری **Product Owner (PO)** مجموعه‌ای محدود و باارزش از **Primary Use Case (PUC)**ها را شناسایی می‌کند. این موارد از مهم‌ترین فعالیت‌های مهم‌ترین واحدهای سازمانی استخراج می‌شوند و قابلیت‌های سطح اولی هستند که جهت اولیه محصول را مشخص می‌کنند.

### شناسایی Primary Use Caseهای پیشنهادی
۱. با Product Owner و نمایندگان مهم‌ترین واحدهای سازمانی جلسه برگزار کنید.
۲. واحدهایی را مشخص کنید که برای هدف محصول اهمیت بیشتری دارند.
۳. از نمایندگان هر واحد بپرسید مهم‌ترین فعالیت‌های آن واحد کدام‌اند.
۴. هر فعالیت منتخب را به شکل یک هدف کاربری بیان کنید که سیستم پیشنهادی باید پشتیبانی کند.
۵. بررسی کنید هدف موردنظر باارزش، قابل‌فهم و به‌اندازه کافی مستقل باشد تا بتوان آن را به‌صورت یک Use Case مدل کرد.
۶. تعداد PUCهای اولیه را عمداً محدود نگه دارید. همه PUCها مطابق متدولوژی Colony دارای اولویت سطح اول هستند.

Primary Use Case بیانگر یک هدف یا قابلیت کاربر است؛ نه یک صفحه، جدول پایگاه داده، مؤلفه فنی یا وظیفه پیاده‌سازی.

### ایجاد یک آیتم PB برای هر PUC
برای هر PUC تأییدشده، یک آیتم مستقل از نوع Use Case در PB پروژه ایجاد کنید. عنوانی کوتاه و مبتنی بر هدف انتخاب کنید و یک User Story مختصر با زبان Product Owner یا کاربر بنویسید. الگوی پیشنهادی:

> به‌عنوان یک [نقش]، می‌خواهم [هدف] را انجام دهم تا [ارزش کسب‌وکاری] حاصل شود.

فرم‌ها، اسناد، فرمول‌های محاسباتی یا نمونه‌های موجود را، هرجا به روشن‌شدن رویه فعلی کسب‌وکار کمک می‌کنند، به شرح یا پیوست آیتم اضافه کنید. قواعد کسب‌وکاری نامشخص را از خود نسازید؛ پرسش‌های باز را برای پیگیری ثبت کنید.

آیتم‌های PUC از رکورد ریشه Product Backlog که در سطر ۱ ایجاد شده است مستقل هستند.

### اولویت و تخمین
تمام PUCهای منتخب مطابق متدولوژی Colony اولویت سطح اول می‌گیرند. تیم باید با Product Owner برای بررسی اهمیت کسب‌وکاری آن‌ها همکاری کند. تخمین تلاش موردنیاز را تیم توسعه و بر اساس روش مورد توافق پروژه انجام می‌دهد. صرفاً برای کامل به نظر رسیدن آیتم، تخمین ساختگی ثبت نکنید.

### اهمیت این مرحله
محدود نگه‌داشتن PB اولیه به PUCهای باارزش، پیچیدگی مراحل ابتدایی را کاهش می‌دهد. این PUCها چشم‌انداز اولیه محصول و مبنایی برای Automated Planning بعدی را فراهم می‌کنند. در ادامه، از طریق Reactionهای نوع Request و Invitation، Use Caseهای مرتبط شناسایی می‌شوند و Use Case Colony به‌تدریج به سمت پوشش کل سیستم گسترش می‌یابد.

### نمونه مقاله
در بخش 7.3.1 مقاله، محیطی برای مدیریت آگهی‌های تجاری تشریح شده است. تیم ابتدا واحدهای سازمانی مهم و فعالیت‌های کلیدی آن‌ها را شناسایی می‌کند و سپس Primary Use Caseهایی مانند مدیریت قراردادها و ثبت سفارش را استخراج می‌کند. این نمونه نشان می‌دهد PUC باید بر یک هدف مهم کاربر یا کسب‌وکار مبتنی باشد.

### مرجع متدولوژی
- مقاله Colony، بخش 6.1: برنامه‌ریزی Product Backlog در مرحله Inception.
- مقاله Colony، بخش 7.3.1: نمونه واقعی مرحله Inception.
- سطر ۲ Table 1: PB / Insert / Usecase / Request / Deriving Usecase.
$guidance_fa$;

-- Verify both language columns for the two Inception rules before committing.
SELECT
    row_no,
    backlog,
    inquiry,
    reaction,
    event,
    length(guidance_md) AS guidance_md_length,
    length(guidance_md_fa) AS guidance_md_fa_length
FROM pulsar.table_1
WHERE row_no IN (1, 2)
ORDER BY row_no;

COMMIT;
