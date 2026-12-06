-- In collaboration with GPT4 Chat Assistant: Bahram
-- Generated from docs/03-METHODOLOGY/colony-table-1-guidance.md
-- Timestamp: 2026-12-06 Asia/Baku
-- Purpose: Populate explanatory Markdown for the explicitly documented Colony Table 1 rows.
-- Safety: Existing non-empty guidance_md values are preserved. No Colony rule fields are modified.

BEGIN;

ALTER TABLE pulsar.table_1
    ADD COLUMN IF NOT EXISTS guidance_md text;

COMMENT ON COLUMN pulsar.table_1.guidance_md IS
    'Markdown explanation for a Colony Table 1 rule; structured table_1 columns remain authoritative for rule matching and execution.';

WITH guidance(row_no, guidance_md) AS (
    VALUES
    (2, $colony_guidance$
## Row 2 — Primary Use Case creation

### English
The Inception phase begins by identifying the system's Primary Use Cases (PUCs). The development team works with the Product Owner to identify the most important activities of the most important organizational units. A PUC represents a high-value system capability from the perspective of a primary actor or user.

The PUC is entered into the Product Backlog (PB). PUCs are deliberately limited in number and share the first-level priority. This keeps the initial backlog focused, reduces early complexity, and provides a basis for automated planning. A PUC can trigger further Use Cases through `Request` or `Invitation` reactions, gradually forming a connected Use Case Colony.

A candidate PUC should express a clear and valuable goal, be decomposable into smaller inquiries, and be suitable for prioritization, estimation, modeling, and validation with stakeholders.

### ترجمه فارسی
مرحله‌ی Inception با شناسایی Use Caseهای اصلی یا **PUC** آغاز می‌شود. تیم توسعه با همکاری Product Owner، مهم‌ترین فعالیت‌های واحدهای سازمانی مهم را شناسایی می‌کند. هر PUC نمایانگر یک قابلیت باارزش سیستم از دید Actor یا کاربر اصلی است.

PUC در Product Backlog یا **PB** ثبت می‌شود. تعداد PUCها عمداً محدود نگه داشته می‌شود و همگی در اولویت سطح اول قرار می‌گیرند. این کار باعث می‌شود Backlog اولیه متمرکز بماند، پیچیدگی مراحل ابتدایی کاهش یابد و مبنایی برای Automated Planning ایجاد شود. هر PUC می‌تواند با Reactionهای نوع `Request` یا `Invitation`، Use Caseهای دیگری را فعال کند و به‌تدریج یک Use Case Colony متصل بسازد.

یک PUC مناسب باید هدفی روشن و باارزش داشته باشد، قابلیت شکسته‌شدن به Inquiryهای کوچک‌تر را داشته باشد و برای اولویت‌بندی، تخمین، مدل‌سازی و اعتبارسنجی با ذی‌نفعان مناسب باشد.

### واژه‌نامه
- **Primary Use Case (PUC):** مورد کاربرد اصلی که مهم‌ترین قابلیت یا هدف سیستم را از دید کاربر اصلی بیان می‌کند.
- **Product Owner (PO):** مسئول تعریف و اولویت‌بندی ارزش محصول و همکاری در شکل‌گیری Product Backlog.
- **Product Backlog (PB):** فهرست اقلام کاری محصول.
- **Automated Planning:** تولید و اولویت‌بندی نظام‌مند کارهای بعدی بر اساس قواعد و وابستگی‌های Colony.
- **Use Case Colony:** شبکه‌ای متصل از Use Caseها و عناصر مرتبط که با Request و Invitation شکل می‌گیرد.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| PUC | A first-level, high-value Use Case selected during Inception. | مورد کاربرد اصلی با اولویت سطح اول |
| Primary Actor | The main user or external role whose goal gives value to the Use Case. | کاربر یا نقش اصلی بیرونی |
| Request | A reaction used when a Use Case needs another Use Case to perform a required activity. | واکنش درخواست برای تأمین فعالیت یا نیاز |
| Invitation | A reaction used when a Use Case produces or changes data for another Use Case to use. | واکنش دعوت برای استفاده از داده یا محصول ایجادشده |

---
$colony_guidance$),
    (4, $colony_guidance$
## Row 4 — Use Case Elaboration

### English
Elaboration is performed for a Use Case at Sprint Backlog level. The purpose of this stage is to examine the Use Case in sufficient detail and progressively derive the inquiries and work items needed to describe its behavior and requirements. Section 6.2 describes sprint-level planning and the creation of inquiries in the Sprint Backlog. Section 6.5 states that Elaboration continues until no further inquiries are produced; completion of this process is associated with row 35.

The canonical Backlog value for this row is **SB (Sprint Backlog)**, as explicitly confirmed for PULSAR. The DOCX Table 1 contains a conflicting PB entry; that entry is treated as a source-document discrepancy and does not change the approved value.

### ترجمه فارسی
مرحله Elaboration برای هر Use Case در سطح Sprint Backlog انجام می‌شود. هدف این مرحله بررسی دقیق Use Case و استخراج تدریجی Inquiryها و اقلام کاری موردنیاز برای توصیف رفتار و نیازمندی‌های آن است. بخش 6.2 برنامه‌ریزی در سطح Sprint و ایجاد Inquiryها در Sprint Backlog را شرح می‌دهد. بخش 6.5 بیان می‌کند که Elaboration تا زمانی ادامه می‌یابد که Inquiry جدیدی تولید نشود؛ پایان این فرایند با سطر ۳۵ مرتبط است.

مقدار قطعی Backlog برای این سطر **SB (Sprint Backlog)** است که برای PULSAR صریحاً تأیید شده است. در Table 1 نسخه DOCX مقدار PB دیده می‌شود؛ این مورد به‌عنوان اختلاف در سند منبع ثبت می‌شود و مقدار تأییدشده را تغییر نمی‌دهد.

### Glossary
- **Elaboration:** Detailed examination and progressive refinement of a Use Case through inquiries.
- **Sprint Backlog (SB):** The backlog in which sprint-level work and inquiries are recorded.
- **Inquiry:** A question or work item derived during analysis and elaboration.

### Terminology table
| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Elaboration | Sprint-level examination and refinement of a Use Case | بررسی و تکمیل تدریجی Use Case در سطح Sprint |
| Sprint Backlog | Backlog containing planned sprint work and inquiries | فهرست کارهای برنامه‌ریزی‌شده Sprint |
| Inquiry | Work item progressively derived during Elaboration | قلم کاری یا پرسش استخراج‌شده در Elaboration |
| Backlog | SB (approved canonical value) | SB؛ مقدار قطعی تأییدشده |

### Unresolved Terminology
- **ELB:** The article does not formally expand this abbreviation.
- The detailed completion criteria for every individual inquiry are not fully specified.

### Methodology reference
- Section 6.2, printed pages 9–10.
- Section 6.5, where the end of Elaboration and row 35 are discussed.
- Table 1, printed page 13.
- Canonical Backlog value: SB, confirmed by the user.
$colony_guidance$),
    (7, $colony_guidance$
## Row 7 — Activity Diagram inquiry

### English
During Elaboration, the team creates and progressively refines an Activity Diagram for each Use Case. The diagram represents the flow of actions and provides a model from which further inquiries, requirements, and products can be identified.

The Activity Diagram is not merely a picture for documentation. In Colony, it is an operational model that drives the creation of subsequent inquiries and supports automated planning. Its actions and data flows help reveal required information, actors, objects, outputs, relationships, and conditions.

The team continues refining the diagram through the Elaboration cycle until no further inquiry is generated. The diagram's completion is therefore determined by the absence of additional inquiries, not simply by the completion of a drawing.

### ترجمه فارسی
در مرحله‌ی Elaboration، تیم برای هر Use Case یک Activity Diagram ایجاد می‌کند و آن را به‌تدریج توسعه می‌دهد. این نمودار جریان فعالیت‌ها را نمایش می‌دهد و مدلی فراهم می‌کند که از روی آن می‌توان Inquiryها، نیازمندی‌ها و محصولات بعدی را استخراج کرد.

Activity Diagram در Colony صرفاً یک تصویر مستنداتی نیست؛ بلکه یک مدل عملیاتی است که تولید Inquiryهای بعدی را هدایت می‌کند و از Automated Planning پشتیبانی می‌کند. فعالیت‌ها و جریان داده در نمودار به شناسایی اطلاعات موردنیاز، Actorها، Objectها، خروجی‌ها، ارتباط‌ها و شرط‌ها کمک می‌کنند.

تیم در چرخه‌ی Elaboration نمودار را تا زمانی توسعه می‌دهد که Inquiry جدیدی تولید نشود. بنابراین تکمیل نمودار با نبود Inquiry بیشتر مشخص می‌شود، نه صرفاً با پایان رسم نمودار.

### واژه‌نامه
- **Activity Diagram:** نمودار رفتاری برای نمایش جریان فعالیت‌ها و تصمیم‌ها در یک Use Case.
- **Elaboration:** مرحله‌ی تحلیل و تکمیل تدریجی جزئیات Use Case و عناصر وابسته.
- **Inquiry:** پرسش یا درخواست مشخصی که تعیین می‌کند سیستم چه کاری انجام دهد یا چه چیزی فراهم کند.
- **Automated Planning:** برنامه‌ریزی مبتنی بر Inquiryها و روابط تعریف‌شده در Table 1.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Activity Diagram | A behavioral model of actions and their flow within a Use Case. | نمودار فعالیت و جریان عملیات |
| Inquiry | A defined question or request that leads to a modeling or implementation task. | پرسش یا درخواست کاری مشخص |
| Elaboration | Iterative refinement of a Use Case and its associated element. | تکمیل و پالایش تکرارشونده |
| Element | A Use Case together with its related objects, events, actions, and reactions. | عنصر شامل Use Case و اجزای وابسته |

---
$colony_guidance$),
    (14, $colony_guidance$
## Rows 14, 28, and 30 — Request reactions for missing requirements or outputs

### English
Section 6.3 explains the `No Output` integrity condition: an input item that has no corresponding output in any element indicates a missing production path. Colony treats this as a requirements gap and triggers a `Request` reaction. The article explicitly points to Table 1 rows 14, 28, and 30 for this behavior.

The purpose of the Request is to make the missing responsibility visible and generate the required follow-up inquiry or Use Case work. It should not be interpreted as permission to invent an output or silently change the model. The responsible element and its inquiry must be identified through the structured Table 1 rule and then handled through the appropriate backlog process.

### ترجمه فارسی
در بخش 6.3 مقاله، شرط یکپارچگی `No Output` توضیح داده شده است: اگر یک قلم ورودی در هیچ‌یک از Elementها خروجی متناظری نداشته باشد، مسیر تولید یا پاسخ‌دهی آن ناقص است. Colony این وضعیت را یک شکاف نیازمندی تلقی می‌کند و Reaction از نوع `Request` را فعال می‌سازد. مقاله برای این رفتار صراحتاً به سطرهای 14، 28 و 30 جدول Table 1 ارجاع می‌دهد.

هدف Request آشکارکردن مسئولیت یا خروجی مفقود و ایجاد Inquiry یا کار پیگیری لازم است. این واکنش به معنای مجازبودن تولید خروجی فرضی یا تغییر بی‌صدای مدل نیست. Element مسئول و Inquiry مربوط باید با استفاده از قاعده‌ی ساختاری Table 1 مشخص و سپس از مسیر مناسب Backlog پیگیری شوند.

### واژه‌نامه
- **No Output:** وضعیتی که در آن یک ورودی، خروجی متناظر در هیچ Element ندارد.
- **Requirement:** نیاز یا قیدی که باید توسط سیستم برآورده شود.
- **Request Reaction:** واکنشی برای درخواست انجام فعالیت یا فراهم‌کردن اطلاعات/خروجی موردنیاز.
- **Integrity Check:** بررسی سازگاری و کامل‌بودن روابط ورودی و خروجی عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| No Output | An input with no corresponding output in any element. | ورودی فاقد خروجی متناظر |
| Requirement | A needed capability, behavior, or constraint of the system. | نیازمندی یا قید سیستم |
| Request Reaction | A reaction that asks another Use Case to perform an activity or provide information. | واکنش درخواست |
| Integrity Check | A check that detects missing or inconsistent input/output relationships. | بررسی یکپارچگی ورودی و خروجی |

---
$colony_guidance$),
    (28, $colony_guidance$
## Rows 14, 28, and 30 — Request reactions for missing requirements or outputs

### English
Section 6.3 explains the `No Output` integrity condition: an input item that has no corresponding output in any element indicates a missing production path. Colony treats this as a requirements gap and triggers a `Request` reaction. The article explicitly points to Table 1 rows 14, 28, and 30 for this behavior.

The purpose of the Request is to make the missing responsibility visible and generate the required follow-up inquiry or Use Case work. It should not be interpreted as permission to invent an output or silently change the model. The responsible element and its inquiry must be identified through the structured Table 1 rule and then handled through the appropriate backlog process.

### ترجمه فارسی
در بخش 6.3 مقاله، شرط یکپارچگی `No Output` توضیح داده شده است: اگر یک قلم ورودی در هیچ‌یک از Elementها خروجی متناظری نداشته باشد، مسیر تولید یا پاسخ‌دهی آن ناقص است. Colony این وضعیت را یک شکاف نیازمندی تلقی می‌کند و Reaction از نوع `Request` را فعال می‌سازد. مقاله برای این رفتار صراحتاً به سطرهای 14، 28 و 30 جدول Table 1 ارجاع می‌دهد.

هدف Request آشکارکردن مسئولیت یا خروجی مفقود و ایجاد Inquiry یا کار پیگیری لازم است. این واکنش به معنای مجازبودن تولید خروجی فرضی یا تغییر بی‌صدای مدل نیست. Element مسئول و Inquiry مربوط باید با استفاده از قاعده‌ی ساختاری Table 1 مشخص و سپس از مسیر مناسب Backlog پیگیری شوند.

### واژه‌نامه
- **No Output:** وضعیتی که در آن یک ورودی، خروجی متناظر در هیچ Element ندارد.
- **Requirement:** نیاز یا قیدی که باید توسط سیستم برآورده شود.
- **Request Reaction:** واکنشی برای درخواست انجام فعالیت یا فراهم‌کردن اطلاعات/خروجی موردنیاز.
- **Integrity Check:** بررسی سازگاری و کامل‌بودن روابط ورودی و خروجی عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| No Output | An input with no corresponding output in any element. | ورودی فاقد خروجی متناظر |
| Requirement | A needed capability, behavior, or constraint of the system. | نیازمندی یا قید سیستم |
| Request Reaction | A reaction that asks another Use Case to perform an activity or provide information. | واکنش درخواست |
| Integrity Check | A check that detects missing or inconsistent input/output relationships. | بررسی یکپارچگی ورودی و خروجی |

---
$colony_guidance$),
    (30, $colony_guidance$
## Rows 14, 28, and 30 — Request reactions for missing requirements or outputs

### English
Section 6.3 explains the `No Output` integrity condition: an input item that has no corresponding output in any element indicates a missing production path. Colony treats this as a requirements gap and triggers a `Request` reaction. The article explicitly points to Table 1 rows 14, 28, and 30 for this behavior.

The purpose of the Request is to make the missing responsibility visible and generate the required follow-up inquiry or Use Case work. It should not be interpreted as permission to invent an output or silently change the model. The responsible element and its inquiry must be identified through the structured Table 1 rule and then handled through the appropriate backlog process.

### ترجمه فارسی
در بخش 6.3 مقاله، شرط یکپارچگی `No Output` توضیح داده شده است: اگر یک قلم ورودی در هیچ‌یک از Elementها خروجی متناظری نداشته باشد، مسیر تولید یا پاسخ‌دهی آن ناقص است. Colony این وضعیت را یک شکاف نیازمندی تلقی می‌کند و Reaction از نوع `Request` را فعال می‌سازد. مقاله برای این رفتار صراحتاً به سطرهای 14، 28 و 30 جدول Table 1 ارجاع می‌دهد.

هدف Request آشکارکردن مسئولیت یا خروجی مفقود و ایجاد Inquiry یا کار پیگیری لازم است. این واکنش به معنای مجازبودن تولید خروجی فرضی یا تغییر بی‌صدای مدل نیست. Element مسئول و Inquiry مربوط باید با استفاده از قاعده‌ی ساختاری Table 1 مشخص و سپس از مسیر مناسب Backlog پیگیری شوند.

### واژه‌نامه
- **No Output:** وضعیتی که در آن یک ورودی، خروجی متناظر در هیچ Element ندارد.
- **Requirement:** نیاز یا قیدی که باید توسط سیستم برآورده شود.
- **Request Reaction:** واکنشی برای درخواست انجام فعالیت یا فراهم‌کردن اطلاعات/خروجی موردنیاز.
- **Integrity Check:** بررسی سازگاری و کامل‌بودن روابط ورودی و خروجی عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| No Output | An input with no corresponding output in any element. | ورودی فاقد خروجی متناظر |
| Requirement | A needed capability, behavior, or constraint of the system. | نیازمندی یا قید سیستم |
| Request Reaction | A reaction that asks another Use Case to perform an activity or provide information. | واکنش درخواست |
| Integrity Check | A check that detects missing or inconsistent input/output relationships. | بررسی یکپارچگی ورودی و خروجی |

---
$colony_guidance$),
    (19, $colony_guidance$
## Row 19 — Invitation reaction for an unused output

### English
Section 6.3 explains the `No Entry` integrity condition: an output item that is not used by any element has no identified consumer. Colony treats this as a potential missing relationship and triggers an `Invitation` reaction. The article explicitly identifies Table 1 row 19 for this behavior.

An Invitation makes the produced data or product available for another element to use. The resulting relationship should connect the producing element to a suitable consuming Use Case. The system should preserve the distinction between an unused output (`Invitation`) and an input without an output (`Request`).

### ترجمه فارسی
در بخش 6.3 مقاله، شرط یکپارچگی `No Entry` توضیح داده شده است: اگر یک قلم خروجی توسط هیچ Elementی استفاده نشود، مصرف‌کننده‌ی مشخصی برای آن وجود ندارد. Colony این وضعیت را یک رابطه‌ی بالقوه‌ی مفقود تلقی می‌کند و Reaction از نوع `Invitation` را فعال می‌سازد. مقاله برای این رفتار به سطر 19 از Table 1 اشاره می‌کند.

Invitation داده یا محصول تولیدشده را برای استفاده‌ی یک Element دیگر در دسترس قرار می‌دهد. رابطه‌ی حاصل باید Element تولیدکننده را به یک Use Case مصرف‌کننده‌ی مناسب متصل کند. سیستم باید تفاوت میان خروجی بدون مصرف‌کننده (`Invitation`) و ورودی فاقد خروجی (`Request`) را حفظ کند.

### واژه‌نامه
- **No Entry:** خروجی‌ای که در هیچ Element دیگری مورد استفاده قرار نگرفته است.
- **Product:** داده یا نتیجه‌ای که یک Use Case تولید می‌کند و می‌تواند در Use Case دیگری مصرف شود.
- **Invitation Reaction:** واکنشی برای دعوت یک Use Case دیگر به استفاده از محصول یا داده‌ی تولیدشده.
- **Consumer:** عنصر یا Use Case دریافت‌کننده و استفاده‌کننده از یک خروجی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| No Entry | An output that is not consumed by any element. | خروجی بدون مصرف‌کننده |
| Product | An output or data item produced by a Use Case. | محصول یا داده‌ی تولیدشده |
| Invitation Reaction | A reaction that exposes a product to another Use Case for use. | واکنش دعوت |
| Consumer | The element that uses a product produced elsewhere. | مصرف‌کننده‌ی خروجی |

---
$colony_guidance$),
    (35, $colony_guidance$
## Row 35 — No Inquiry and completion of Elaboration

### English
Elaboration continues while the Activity Diagram produces new inquiries. When no further inquiry is generated, the `No Inquiry` condition is reached. The Activity Diagram is then marked `Completed`, and the corresponding Use Case is moved to `Done`, which signals readiness to enter Construction.

Before this transition, developers and technical experts review the inquiries for correctness, consistency, completeness, and testability, and verify alignment with the system architecture and design. Any issue should be clarified with the Product Owner and relevant stakeholders.

`No Inquiry` is therefore a process completion condition. It must not be treated as an ordinary inquiry or as evidence that implementation and testing have already been completed.

### ترجمه فارسی
مرحله‌ی Elaboration تا زمانی ادامه می‌یابد که Activity Diagram، Inquiry جدید تولید کند. هنگامی که Inquiry دیگری ایجاد نشود، شرط `No Inquiry` برقرار می‌شود. در این وضعیت، Activity Diagram به حالت `Completed` می‌رود و Use Case متناظر به حالت `Done` تغییر می‌کند؛ این تغییر نشان‌دهنده‌ی آمادگی ورود به مرحله‌ی Construction است.

پیش از این انتقال، توسعه‌دهندگان و متخصصان فنی باید Inquiryها را از نظر صحت، سازگاری، کامل‌بودن و آزمون‌پذیری بررسی کنند و هم‌راستایی آن‌ها با معماری و طراحی سیستم را بسنجند. هر ابهام یا اشکال باید با Product Owner و ذی‌نفعان مربوطه روشن شود.

بنابراین `No Inquiry` یک شرط پایان فرایند Elaboration است؛ نباید آن را یک Inquiry معمولی یا نشانه‌ی تکمیل پیاده‌سازی و آزمون تلقی کرد.

### واژه‌نامه
- **No Inquiry:** شرطی که نشان می‌دهد Inquiry جدیدی از مدل فعلی تولید نمی‌شود.
- **Completed:** وضعیت تکمیل Activity Diagram.
- **Done:** وضعیت Use Case که آمادگی آن برای ورود به Construction را نشان می‌دهد.
- **Testability:** قابلیت تبدیل یک نیازمندی یا Inquiry به معیار یا آزمون قابل ارزیابی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| No Inquiry | No additional inquiry can be derived from the current elaboration model. | نبود Inquiry جدید |
| Completed | The completed state of the Activity Diagram. | وضعیت تکمیل‌شده‌ی نمودار |
| Done | The Use Case state indicating readiness for Construction. | آماده برای ورود به ساخت |
| Testability | The degree to which an inquiry can be objectively tested. | آزمون‌پذیری |

---
$colony_guidance$),
    (36, $colony_guidance$
## Row 36 — Start of Construction

### English
Construction starts when a Use Case in the Product Backlog changes its state to `Done`. This indicates that the Use Case has completed the required Elaboration work and is ready for implementation.

The Construction phase turns the elaborated model and its technical documentation into working software. The transition is controlled by the Use Case state; it should not be inferred merely from the existence of an Activity Diagram or from an individual inquiry being completed.

### ترجمه فارسی
مرحله‌ی Construction زمانی آغاز می‌شود که وضعیت یک Use Case در Product Backlog به `Done` تغییر کند. این وضعیت نشان می‌دهد کارهای لازم در مرحله‌ی Elaboration تکمیل شده و Use Case برای پیاده‌سازی آماده است.

در مرحله‌ی Construction، مدل تکمیل‌شده و مستندات فنی آن به نرم‌افزار قابل اجرا تبدیل می‌شوند. این انتقال بر اساس وضعیت Use Case کنترل می‌شود؛ صرف وجود Activity Diagram یا تکمیل یک Inquiry به‌تنهایی برای آغاز Construction کافی نیست.

### واژه‌نامه
- **Construction:** مرحله‌ی پیاده‌سازی نرم‌افزار بر اساس مدل و مستندات تکمیل‌شده.
- **Done:** وضعیت Use Case آماده‌ی ورود به Construction.
- **Technical Documentation:** مستندات فنی حاصل از تحلیل و مدل‌سازی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Construction | The lifecycle phase in which the elaborated Use Case is implemented. | مرحله‌ی ساخت و پیاده‌سازی |
| Done | The state that authorizes the Use Case to proceed to Construction. | وضعیت آمادگی برای ساخت |
| Technical Documentation | The technical descriptions and models used to implement the Use Case. | مستندات فنی پیاده‌سازی |

---
$colony_guidance$),
    (37, $colony_guidance$
## Row 37 — Code Generation

### English
The Code Generation event initiates implementation work. A code generator may create draft code from the Activity Diagram and its modeled data. The generated code provides standard default features represented in the model; it is a starting point, not automatically the final implementation.

The development team reviews the generated code and accompanying technical documents, adds explanations where necessary, and creates the main code that implements the required functionality. The resulting implementation must reflect the approved model and technical documentation.

### ترجمه فارسی
رویداد Code Generation آغازگر فعالیت‌های پیاده‌سازی است. ابزار تولید کد می‌تواند بر اساس Activity Diagram و داده‌های مدل‌شده، کد اولیه ایجاد کند. کد تولیدشده قابلیت‌های استاندارد و پیش‌فرضی را که در مدل مشخص شده‌اند فراهم می‌کند؛ اما نقطه‌ی شروع است و لزوماً پیاده‌سازی نهایی محسوب نمی‌شود.

تیم توسعه کد تولیدشده و مستندات فنی همراه آن را بررسی می‌کند، در صورت نیاز توضیحات تکمیلی می‌افزاید و کد اصلیِ پیاده‌ساز قابلیت‌های موردنیاز را ایجاد می‌کند. پیاده‌سازی نهایی باید با مدل تأییدشده و مستندات فنی سازگار باشد.

### واژه‌نامه
- **Code Generation:** تولید خودکار کد اولیه از روی مدل.
- **Draft Code:** کد اولیه‌ی تولیدشده که نیازمند بررسی و تکمیل است.
- **Main Code:** کد اصلی که قابلیت‌های نهایی نرم‌افزار را پیاده‌سازی می‌کند.
- **Activity Diagram:** منبع مدل‌محور تولید کد اولیه.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Code Generation | Creating draft source code from a model. | تولید کد از روی مدل |
| Draft Code | Preliminary generated code that requires review and completion. | کد اولیه |
| Main Code | The implementation that delivers the required software behavior. | کد اصلی پیاده‌سازی |
| Model | The structured representation used to guide implementation. | مدل ساختاریافته |

---
$colony_guidance$),
    (38, $colony_guidance$
## Rows 38–40 — Construction tests

### English
After implementation, the Use Case proceeds through the testing activities defined in Table 1.

- **Row 38 — Interaction Objects Test:** checks interactions among software objects. Colony can support this test by creating an `Invitation` for a Product or a `Request` for a Requirement. The test verifies that the modeled objects can interact as intended.
- **Row 39 — Integration Test:** checks the integrity of the integrated elements and their data. The article describes two automatic integrity conditions: `No Entry`, which triggers an `Invitation` (row 19), and `No Output`, which triggers a `Request` (rows 14, 28, and 30).
- **Row 40 — Acknowledge Test:** evaluates overall software quality by finding and fixing defects, validating requirements, and verifying functionality. Part of this checking is supported by the Condition Table.

These tests are distinct checkpoints. Passing one test does not imply that the later tests have been completed.

### ترجمه فارسی
پس از پیاده‌سازی، Use Case مطابق قواعد Table 1 از فعالیت‌های آزمون عبور می‌کند.

- **سطر 38 — Interaction Objects Test:** تعامل میان Objectهای نرم‌افزار را بررسی می‌کند. Colony می‌تواند برای یک Product، واکنش `Invitation` و برای یک Requirement، واکنش `Request` ایجاد کند. هدف آزمون، بررسی امکان تعامل صحیح Objectهای مدل‌شده است.
- **سطر 39 — Integration Test:** یکپارچگی Elementهای ترکیب‌شده و داده‌های آن‌ها را بررسی می‌کند. مقاله دو شرط خودکار برای بررسی یکپارچگی معرفی می‌کند: `No Entry` که به `Invitation` منجر می‌شود (سطر 19)، و `No Output` که به `Request` منجر می‌شود (سطرهای 14، 28 و 30).
- **سطر 40 — Acknowledge Test:** کیفیت کلی نرم‌افزار را از طریق کشف و رفع عیب‌ها، اعتبارسنجی نیازمندی‌ها و تأیید عملکرد بررسی می‌کند. بخشی از این بررسی با Condition Table پشتیبانی می‌شود.

این آزمون‌ها نقاط کنترل مجزا هستند. موفقیت در یک آزمون به معنای تکمیل آزمون‌های بعدی نیست.

### واژه‌نامه
- **Interaction Objects Test:** آزمون تعامل میان Objectهای نرم‌افزار.
- **Integration Test:** آزمون یکپارچگی اجزا و داده‌های متصل.
- **Acknowledge Test:** آزمون تأیید کیفیت و انطباق عملکرد با نیازمندی‌ها.
- **Condition Table:** جدولی برای کنترل شرایط پذیرش ورودی و تغییر وضعیت نهایی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Interaction Objects Test | Verifies that modeled objects interact correctly. | آزمون تعامل اشیا |
| Integration Test | Verifies consistency across integrated elements and data. | آزمون یکپارچگی |
| Acknowledge Test | Checks defects, requirements, and functional correctness. | آزمون تأیید |
| Condition Table | Defines conditions for accepting inputs and changing final states. | جدول شرایط |

---
$colony_guidance$),
    (39, $colony_guidance$
## Rows 38–40 — Construction tests

### English
After implementation, the Use Case proceeds through the testing activities defined in Table 1.

- **Row 38 — Interaction Objects Test:** checks interactions among software objects. Colony can support this test by creating an `Invitation` for a Product or a `Request` for a Requirement. The test verifies that the modeled objects can interact as intended.
- **Row 39 — Integration Test:** checks the integrity of the integrated elements and their data. The article describes two automatic integrity conditions: `No Entry`, which triggers an `Invitation` (row 19), and `No Output`, which triggers a `Request` (rows 14, 28, and 30).
- **Row 40 — Acknowledge Test:** evaluates overall software quality by finding and fixing defects, validating requirements, and verifying functionality. Part of this checking is supported by the Condition Table.

These tests are distinct checkpoints. Passing one test does not imply that the later tests have been completed.

### ترجمه فارسی
پس از پیاده‌سازی، Use Case مطابق قواعد Table 1 از فعالیت‌های آزمون عبور می‌کند.

- **سطر 38 — Interaction Objects Test:** تعامل میان Objectهای نرم‌افزار را بررسی می‌کند. Colony می‌تواند برای یک Product، واکنش `Invitation` و برای یک Requirement، واکنش `Request` ایجاد کند. هدف آزمون، بررسی امکان تعامل صحیح Objectهای مدل‌شده است.
- **سطر 39 — Integration Test:** یکپارچگی Elementهای ترکیب‌شده و داده‌های آن‌ها را بررسی می‌کند. مقاله دو شرط خودکار برای بررسی یکپارچگی معرفی می‌کند: `No Entry` که به `Invitation` منجر می‌شود (سطر 19)، و `No Output` که به `Request` منجر می‌شود (سطرهای 14، 28 و 30).
- **سطر 40 — Acknowledge Test:** کیفیت کلی نرم‌افزار را از طریق کشف و رفع عیب‌ها، اعتبارسنجی نیازمندی‌ها و تأیید عملکرد بررسی می‌کند. بخشی از این بررسی با Condition Table پشتیبانی می‌شود.

این آزمون‌ها نقاط کنترل مجزا هستند. موفقیت در یک آزمون به معنای تکمیل آزمون‌های بعدی نیست.

### واژه‌نامه
- **Interaction Objects Test:** آزمون تعامل میان Objectهای نرم‌افزار.
- **Integration Test:** آزمون یکپارچگی اجزا و داده‌های متصل.
- **Acknowledge Test:** آزمون تأیید کیفیت و انطباق عملکرد با نیازمندی‌ها.
- **Condition Table:** جدولی برای کنترل شرایط پذیرش ورودی و تغییر وضعیت نهایی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Interaction Objects Test | Verifies that modeled objects interact correctly. | آزمون تعامل اشیا |
| Integration Test | Verifies consistency across integrated elements and data. | آزمون یکپارچگی |
| Acknowledge Test | Checks defects, requirements, and functional correctness. | آزمون تأیید |
| Condition Table | Defines conditions for accepting inputs and changing final states. | جدول شرایط |

---
$colony_guidance$),
    (40, $colony_guidance$
## Rows 38–40 — Construction tests

### English
After implementation, the Use Case proceeds through the testing activities defined in Table 1.

- **Row 38 — Interaction Objects Test:** checks interactions among software objects. Colony can support this test by creating an `Invitation` for a Product or a `Request` for a Requirement. The test verifies that the modeled objects can interact as intended.
- **Row 39 — Integration Test:** checks the integrity of the integrated elements and their data. The article describes two automatic integrity conditions: `No Entry`, which triggers an `Invitation` (row 19), and `No Output`, which triggers a `Request` (rows 14, 28, and 30).
- **Row 40 — Acknowledge Test:** evaluates overall software quality by finding and fixing defects, validating requirements, and verifying functionality. Part of this checking is supported by the Condition Table.

These tests are distinct checkpoints. Passing one test does not imply that the later tests have been completed.

### ترجمه فارسی
پس از پیاده‌سازی، Use Case مطابق قواعد Table 1 از فعالیت‌های آزمون عبور می‌کند.

- **سطر 38 — Interaction Objects Test:** تعامل میان Objectهای نرم‌افزار را بررسی می‌کند. Colony می‌تواند برای یک Product، واکنش `Invitation` و برای یک Requirement، واکنش `Request` ایجاد کند. هدف آزمون، بررسی امکان تعامل صحیح Objectهای مدل‌شده است.
- **سطر 39 — Integration Test:** یکپارچگی Elementهای ترکیب‌شده و داده‌های آن‌ها را بررسی می‌کند. مقاله دو شرط خودکار برای بررسی یکپارچگی معرفی می‌کند: `No Entry` که به `Invitation` منجر می‌شود (سطر 19)، و `No Output` که به `Request` منجر می‌شود (سطرهای 14، 28 و 30).
- **سطر 40 — Acknowledge Test:** کیفیت کلی نرم‌افزار را از طریق کشف و رفع عیب‌ها، اعتبارسنجی نیازمندی‌ها و تأیید عملکرد بررسی می‌کند. بخشی از این بررسی با Condition Table پشتیبانی می‌شود.

این آزمون‌ها نقاط کنترل مجزا هستند. موفقیت در یک آزمون به معنای تکمیل آزمون‌های بعدی نیست.

### واژه‌نامه
- **Interaction Objects Test:** آزمون تعامل میان Objectهای نرم‌افزار.
- **Integration Test:** آزمون یکپارچگی اجزا و داده‌های متصل.
- **Acknowledge Test:** آزمون تأیید کیفیت و انطباق عملکرد با نیازمندی‌ها.
- **Condition Table:** جدولی برای کنترل شرایط پذیرش ورودی و تغییر وضعیت نهایی.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Interaction Objects Test | Verifies that modeled objects interact correctly. | آزمون تعامل اشیا |
| Integration Test | Verifies consistency across integrated elements and data. | آزمون یکپارچگی |
| Acknowledge Test | Checks defects, requirements, and functional correctness. | آزمون تأیید |
| Condition Table | Defines conditions for accepting inputs and changing final states. | جدول شرایط |

---
$colony_guidance$),
    (41, $colony_guidance$
## Row 41 — Prepare User Guide

### English
After the Construction tests, the Use Case proceeds to preparation of the User Guide. The guide explains how users operate the delivered functionality and supports the handover toward the Transition phase.

The guide should be consistent with the implemented behavior and the tested system. It should not describe unimplemented features or bypass the acceptance and transition activities that follow.

### ترجمه فارسی
پس از آزمون‌های Construction، Use Case وارد مرحله‌ی آماده‌سازی User Guide می‌شود. این راهنما نحوه‌ی استفاده از قابلیت پیاده‌سازی‌شده را برای کاربران توضیح می‌دهد و از تحویل سیستم به مرحله‌ی Transition پشتیبانی می‌کند.

محتوای راهنما باید با رفتار واقعی نرم‌افزار و نسخه‌ی آزمون‌شده سازگار باشد. راهنما نباید قابلیت‌های پیاده‌سازی‌نشده را توصیف کند یا جایگزین فعالیت‌های پذیرش و انتقال بعدی شود.

### واژه‌نامه
- **User Guide:** راهنمای استفاده از قابلیت‌های نرم‌افزار برای کاربران.
- **Handover:** انتقال محصول یا قابلیت تکمیل‌شده به مرحله‌ی بعدی چرخه‌ی عمر.
- **Transition:** مرحله‌ی ارائه، آزمون نهایی و آماده‌سازی برای بهره‌برداری.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| User Guide | User-facing instructions for operating the implemented functionality. | راهنمای کاربر |
| Handover | Transfer of a completed capability to the next lifecycle stage. | تحویل به مرحله‌ی بعد |
| Transition | The lifecycle phase for demo, validation, conversion, and user preparation. | مرحله‌ی انتقال |

---
$colony_guidance$),
    (42, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (43, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (44, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (45, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (46, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (47, $colony_guidance$
## Rows 42–47 — Transition activities

### English
The Transition phase prepares the implemented Use Case for operational use. Section 6 identifies the following activities in Table 1:

1. Present Demo
2. Beta Testing
3. Interface Testing
4. Parallel Operation Test
5. Data Conversion
6. User Training

These activities validate the solution in increasingly realistic conditions, prepare users, and support the move from development to operation. The order and state transitions must follow the structured rules in Table 1. The article states that completion of this phase follows the Unified Process (UP).

### ترجمه فارسی
مرحله‌ی Transition، Use Case پیاده‌سازی‌شده را برای استفاده‌ی عملیاتی آماده می‌کند. بخش ۶ مقاله فعالیت‌های زیر را برای این مرحله در Table 1 مشخص می‌کند:

1. ارائه‌ی Demo
2. آزمون Beta
3. آزمون رابط‌ها
4. آزمون اجرای موازی
5. تبدیل داده
6. آموزش کاربران

این فعالیت‌ها راه‌حل را در شرایطی هرچه نزدیک‌تر به محیط واقعی اعتبارسنجی می‌کنند، کاربران را آماده می‌سازند و انتقال از توسعه به بهره‌برداری را پشتیبانی می‌کنند. ترتیب فعالیت‌ها و تغییر وضعیت‌ها باید مطابق قواعد ساختاری Table 1 باشد. مقاله تکمیل این مرحله را تابع قواعد Unified Process (UP) می‌داند.

### واژه‌نامه
- **Transition:** مرحله‌ی انتقال محصول از توسعه به بهره‌برداری.
- **Present Demo:** ارائه‌ی نسخه‌ی قابل نمایش برای بررسی ذی‌نفعان.
- **Beta Testing:** ارزیابی نسخه توسط کاربران یا گروهی نزدیک به کاربران واقعی.
- **Interface Testing:** بررسی صحت تعامل میان رابط‌ها و اجزای متصل.
- **Parallel Operation Test:** اجرای موازی راه‌حل جدید و روش/سیستم موجود برای مقایسه و اطمینان.
- **Data Conversion:** تبدیل و انتقال داده‌ها به ساختار یا قالب جدید.
- **User Training:** آموزش کاربران برای کار با سیستم.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Present Demo | Demonstration of the implemented Use Case to stakeholders. | ارائه‌ی نسخه‌ی نمایشی |
| Beta Testing | Evaluation by representative users before full operational release. | آزمون بتا |
| Interface Testing | Verification of interactions across system interfaces. | آزمون رابط |
| Parallel Operation Test | Running old and new processes in parallel for validation. | آزمون اجرای موازی |
| Data Conversion | Transforming existing data for use in the new system. | تبدیل داده |
| User Training | Preparing users to operate the delivered system. | آموزش کاربران |

---
$colony_guidance$),
    (48, $colony_guidance$
## Rows 48–50 — Maintenance

### English
Maintenance handles changes after a Use Case has become part of the application. Section 6.5 distinguishes between two kinds of change:

- A change that requires a new Use Case creates a new Product Backlog item and expands the product scope. It follows the Inception path.
- A change to an existing element modifies the Sprint Backlog for that element. Its Elaboration work is repeated in the relevant sprint.

Requirements may generate `Request` reactions in the Sprint Backlog, while Products may generate `Invitation` reactions. This keeps the application responsive to changing needs while preserving the distinction between extending the product with a new Use Case and modifying an existing element.

### ترجمه فارسی
Maintenance تغییرات پس از تبدیل‌شدن یک Use Case به بخشی از نرم‌افزار را مدیریت می‌کند. بخش 6.5 مقاله دو نوع تغییر را از یکدیگر متمایز می‌کند:

- تغییری که به Use Case جدید نیاز دارد، یک قلم جدید در Product Backlog ایجاد می‌کند و دامنه‌ی محصول را گسترش می‌دهد. این تغییر از مسیر Inception پیگیری می‌شود.
- تغییری که مربوط به یک Element موجود است، Sprint Backlog همان Element را اصلاح می‌کند. فعالیت‌های Elaboration آن Element در Sprint مربوطه تکرار می‌شود.

Requirementها می‌توانند در Sprint Backlog واکنش‌های `Request` ایجاد کنند و Productها می‌توانند واکنش‌های `Invitation` ایجاد کنند. به این ترتیب، نرم‌افزار در برابر نیازهای متغیر پاسخ‌گو می‌ماند و در عین حال تفاوت میان توسعه‌ی محصول با Use Case جدید و اصلاح یک Element موجود حفظ می‌شود.

### واژه‌نامه
- **Maintenance:** نگهداری و تکامل سیستم پس از ورود به بهره‌برداری.
- **New Use Case:** قابلیت یا هدف جدیدی که دامنه‌ی محصول را گسترش می‌دهد.
- **Existing Element:** عنصر موجودی که نیازمند اصلاح یا تکمیل است.
- **Editing Queue:** صف پیگیری تغییرات مربوط به عناصر موجود.
- **Sprint Backlog (SB):** فهرست کارهای انتخاب‌شده برای Sprint و پیگیری Elaboration عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Maintenance | Ongoing evolution of the application after delivery. | نگهداری و تکامل |
| New Use Case | A new capability that expands product scope and enters PB through Inception. | Use Case جدید |
| Existing Element | A delivered element that is changed without creating a new Use Case. | عنصر موجود |
| Editing Queue | The work queue for changes to existing elements. | صف اصلاح |
| Sprint Backlog | The sprint-level plan for elaborating and completing element work. | فهرست کارهای Sprint |

---
$colony_guidance$),
    (49, $colony_guidance$
## Rows 48–50 — Maintenance

### English
Maintenance handles changes after a Use Case has become part of the application. Section 6.5 distinguishes between two kinds of change:

- A change that requires a new Use Case creates a new Product Backlog item and expands the product scope. It follows the Inception path.
- A change to an existing element modifies the Sprint Backlog for that element. Its Elaboration work is repeated in the relevant sprint.

Requirements may generate `Request` reactions in the Sprint Backlog, while Products may generate `Invitation` reactions. This keeps the application responsive to changing needs while preserving the distinction between extending the product with a new Use Case and modifying an existing element.

### ترجمه فارسی
Maintenance تغییرات پس از تبدیل‌شدن یک Use Case به بخشی از نرم‌افزار را مدیریت می‌کند. بخش 6.5 مقاله دو نوع تغییر را از یکدیگر متمایز می‌کند:

- تغییری که به Use Case جدید نیاز دارد، یک قلم جدید در Product Backlog ایجاد می‌کند و دامنه‌ی محصول را گسترش می‌دهد. این تغییر از مسیر Inception پیگیری می‌شود.
- تغییری که مربوط به یک Element موجود است، Sprint Backlog همان Element را اصلاح می‌کند. فعالیت‌های Elaboration آن Element در Sprint مربوطه تکرار می‌شود.

Requirementها می‌توانند در Sprint Backlog واکنش‌های `Request` ایجاد کنند و Productها می‌توانند واکنش‌های `Invitation` ایجاد کنند. به این ترتیب، نرم‌افزار در برابر نیازهای متغیر پاسخ‌گو می‌ماند و در عین حال تفاوت میان توسعه‌ی محصول با Use Case جدید و اصلاح یک Element موجود حفظ می‌شود.

### واژه‌نامه
- **Maintenance:** نگهداری و تکامل سیستم پس از ورود به بهره‌برداری.
- **New Use Case:** قابلیت یا هدف جدیدی که دامنه‌ی محصول را گسترش می‌دهد.
- **Existing Element:** عنصر موجودی که نیازمند اصلاح یا تکمیل است.
- **Editing Queue:** صف پیگیری تغییرات مربوط به عناصر موجود.
- **Sprint Backlog (SB):** فهرست کارهای انتخاب‌شده برای Sprint و پیگیری Elaboration عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Maintenance | Ongoing evolution of the application after delivery. | نگهداری و تکامل |
| New Use Case | A new capability that expands product scope and enters PB through Inception. | Use Case جدید |
| Existing Element | A delivered element that is changed without creating a new Use Case. | عنصر موجود |
| Editing Queue | The work queue for changes to existing elements. | صف اصلاح |
| Sprint Backlog | The sprint-level plan for elaborating and completing element work. | فهرست کارهای Sprint |

---
$colony_guidance$),
    (50, $colony_guidance$
## Rows 48–50 — Maintenance

### English
Maintenance handles changes after a Use Case has become part of the application. Section 6.5 distinguishes between two kinds of change:

- A change that requires a new Use Case creates a new Product Backlog item and expands the product scope. It follows the Inception path.
- A change to an existing element modifies the Sprint Backlog for that element. Its Elaboration work is repeated in the relevant sprint.

Requirements may generate `Request` reactions in the Sprint Backlog, while Products may generate `Invitation` reactions. This keeps the application responsive to changing needs while preserving the distinction between extending the product with a new Use Case and modifying an existing element.

### ترجمه فارسی
Maintenance تغییرات پس از تبدیل‌شدن یک Use Case به بخشی از نرم‌افزار را مدیریت می‌کند. بخش 6.5 مقاله دو نوع تغییر را از یکدیگر متمایز می‌کند:

- تغییری که به Use Case جدید نیاز دارد، یک قلم جدید در Product Backlog ایجاد می‌کند و دامنه‌ی محصول را گسترش می‌دهد. این تغییر از مسیر Inception پیگیری می‌شود.
- تغییری که مربوط به یک Element موجود است، Sprint Backlog همان Element را اصلاح می‌کند. فعالیت‌های Elaboration آن Element در Sprint مربوطه تکرار می‌شود.

Requirementها می‌توانند در Sprint Backlog واکنش‌های `Request` ایجاد کنند و Productها می‌توانند واکنش‌های `Invitation` ایجاد کنند. به این ترتیب، نرم‌افزار در برابر نیازهای متغیر پاسخ‌گو می‌ماند و در عین حال تفاوت میان توسعه‌ی محصول با Use Case جدید و اصلاح یک Element موجود حفظ می‌شود.

### واژه‌نامه
- **Maintenance:** نگهداری و تکامل سیستم پس از ورود به بهره‌برداری.
- **New Use Case:** قابلیت یا هدف جدیدی که دامنه‌ی محصول را گسترش می‌دهد.
- **Existing Element:** عنصر موجودی که نیازمند اصلاح یا تکمیل است.
- **Editing Queue:** صف پیگیری تغییرات مربوط به عناصر موجود.
- **Sprint Backlog (SB):** فهرست کارهای انتخاب‌شده برای Sprint و پیگیری Elaboration عناصر.

### جدول اصطلاحات
| Term | Definition in Colony | معادل / توضیح فارسی |
|---|---|---|
| Maintenance | Ongoing evolution of the application after delivery. | نگهداری و تکامل |
| New Use Case | A new capability that expands product scope and enters PB through Inception. | Use Case جدید |
| Existing Element | A delivered element that is changed without creating a new Use Case. | عنصر موجود |
| Editing Queue | The work queue for changes to existing elements. | صف اصلاح |
| Sprint Backlog | The sprint-level plan for elaborating and completing element work. | فهرست کارهای Sprint |

---
$colony_guidance$)
)
UPDATE pulsar.table_1 AS t
SET guidance_md = g.guidance_md
FROM guidance AS g
WHERE t.row_no = g.row_no
  AND NULLIF(BTRIM(t.guidance_md), '') IS NULL;

-- Review the affected rows before committing.
SELECT
    row_no,
    CASE
        WHEN NULLIF(BTRIM(guidance_md), '') IS NULL THEN 'EMPTY'
        ELSE 'POPULATED'
    END AS guidance_status,
    LEFT(guidance_md, 180) AS guidance_preview
FROM pulsar.table_1
WHERE row_no IN (2, 7, 14, 28, 30, 19, 35, 36, 37, 38, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50)
ORDER BY row_no;

-- Confirm the number of populated guidance rows.
SELECT COUNT(*) AS populated_guidance_rows
FROM pulsar.table_1
WHERE NULLIF(BTRIM(guidance_md), '') IS NOT NULL;

-- COMMIT only after reviewing the SELECT results.
-- If anything is unexpected, execute ROLLBACK instead.
-- COMMIT;
-- ROLLBACK;

