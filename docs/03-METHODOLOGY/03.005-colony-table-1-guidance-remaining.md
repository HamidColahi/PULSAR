# Colony Table 1 — Guidance for Rows with Empty guidance_md

**Source article:** Colony: A New Agile Hybrid Methodology for Software Development Inspired by Jellyfish Systems  
**Scope:** 28 rows not covered by the existing guidance document.  
**Source basis:** Section 6 and Table 1 in the article PDF and DOCX.  
**Format:** English explanation, Persian translation, glossary, bilingual terminology table, unresolved terminology, and source reference.

> Source policy: no standalone Table 1 document and no external source has been used. Where the article provides narrative explanation, it is used as context. Where only Table 1 describes a row, the guidance is limited to the table fields.

> **Canonical decision for Row 4:** The approved Backlog value is `SB` (Sprint Backlog). The DOCX Table 1 contains a conflicting `PB` value, but the user's explicit source decision establishes `SB` as the value to use in PULSAR. Section 6.5 is also consistent with Elaboration at Sprint Backlog level.


---

## Row 1 — Colony Inception

### Table 1 record

| Field | Article value |
|---|---|
| Event | Colony Inception |
| Reaction | Start |
| Inquiry | Product Backlog |
| Action | Create |
| Start State | If it doesn't exist |
| Final State | Ready |
| Backlog | PB |
| RP | X = owner + 1 |
| PBI/SBI | (Product Backlog) |

### English

Section 6.1: the team and Product Owner identify and define Primary Use Cases, initially limiting PB to the most important organizational activities. Create PB only when absent.

### ترجمه فارسی

بخش 6.1: تیم و Product Owner، Primary Use Caseها را شناسایی و تعریف می‌کنند و در ابتدا PB را به مهم‌ترین فعالیت‌های سازمانی محدود می‌سازند. PB فقط در صورت نبودن ایجاد می‌شود.

### Glossary

- **Colony Inception**: Event label in the lifecycle rule.
- **Start**: Reaction label recorded for this row.
- **Product Backlog**: Inquiry or work item specified by Table 1.
- **(Product Backlog)**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Colony Inception | رویداد ثبت‌شده در جدول |
| Reaction | Start | واکنش ثبت‌شده در جدول |
| Inquiry | Product Backlog | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Create | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | If it doesn't exist | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X = owner + 1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The owner identity and exact calculation/lookup semantics of X = owner + 1 are not fully formalized.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 3 — Use Case Definition

### Table 1 record

| Field | Article value |
|---|---|
| Event | Use case Definition |
| Reaction | Start |
| Inquiry | Use case |
| Action | Update |
| Start State | Create |
| Final State | Ready |
| Backlog | SB |
| RP | X |
| PBI/SBI | Use case Definition |

### English

The row updates a Use Case from Create to Ready. Section 6.2 describes a Use Case as how a system interacts with a user or another system to achieve a goal.

### ترجمه فارسی

این سطر Use Case را از Create به Ready تغییر می‌دهد. بخش 6.2، Use Case را نحوه تعامل سیستم با کاربر یا سیستم دیگر برای دستیابی به هدف معرفی می‌کند.

### Glossary

- **Use case Definition**: Event label in the lifecycle rule.
- **Start**: Reaction label recorded for this row.
- **Use case**: Inquiry or work item specified by Table 1.
- **Use case Definition**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Use case Definition | رویداد ثبت‌شده در جدول |
| Reaction | Start | واکنش ثبت‌شده در جدول |
| Inquiry | Use case | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Create | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The article provides no complete acceptance checklist for Use Case Definition.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 4 — Use Case Elaboration

### Table 1 record

| Field | Article value |
|---|---|
| Event | Use case Elaboration |
| Reaction | Start |
| Inquiry | Use case |
| Action | Update |
| Start State | Ready |
| Final State | ELB |
| Backlog | PDF: SB; DOCX: PB |
| RP | X |
| PBI/SBI | Use case |

### English

Section 6.2 describes Elaboration as sprint-level planning and progressive inquiry creation. Section 6.5 says Elaboration continues at SB level until no more inquiries are produced. The approved Backlog value for this row is SB.

### ترجمه فارسی

بخش 6.2، Elaboration را برنامه‌ریزی در سطح Sprint و تولید تدریجی Inquiry می‌داند. بخش 6.5 می‌گوید Elaboration در سطح SB تا نبود Inquiry جدید ادامه می‌یابد. PDF و DOCX درباره Backlog این سطر اختلاف دارند.

### Glossary

- **Use case Elaboration**: Event label in the lifecycle rule.
- **Start**: Reaction label recorded for this row.
- **Use case**: Inquiry or work item specified by Table 1.
- **Use case**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Use case Elaboration | رویداد ثبت‌شده در جدول |
| Reaction | Start | واکنش ثبت‌شده در جدول |
| Inquiry | Use case | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | PDF: SB; DOCX: PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | ELB | وضعیت نهایی |
| RP | X | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- CANONICAL VALUE: SB, as explicitly confirmed by the user. The DOCX's PB entry is treated as a source-document discrepancy, not as the PULSAR value. Section 6.5 supports Elaboration at SB level and refers to rows 4 and 35. ELB is not formally expanded in the article.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 5 — Create Sprint Backlog

### Table 1 record

| Field | Article value |
|---|---|
| Event | Use case |
| Reaction | Create |
| Inquiry | Sprint Backlog |
| Action | Insert |
| Start State | If it doesn't exist |
| Final State | Ready |
| Backlog | SB |
| RP | — |
| PBI/SBI | Sprint Backlog |

### English

Section 6.2 says sprint planning is performed for each Use Case; SB contains sprint work and includes Sprint Goal, List of People, User Story, and Demo date.

### ترجمه فارسی

بخش 6.2 می‌گوید برنامه‌ریزی Sprint برای هر Use Case انجام می‌شود؛ SB کارهای Sprint را دربر می‌گیرد و شامل Sprint Goal، List of People، User Story و تاریخ Demo است.

### Glossary

- **Use case**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Sprint Backlog**: Inquiry or work item specified by Table 1.
- **Sprint Backlog**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Use case | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Sprint Backlog | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | If it doesn't exist | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | — | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Selection rules for sprint membership and reuse of an existing Sprint Backlog are not specified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 6 — Create Activity Diagram

### Table 1 record

| Field | Article value |
|---|---|
| Event | Use case |
| Reaction | Create |
| Inquiry | Activity Diagram |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1 |
| PBI/SBI | Activity Diagram |

### English

Section 6.2 defines Activity Diagram as a graphical model of action flows in a Use Case, from which further events and inquiries are derived.

### ترجمه فارسی

بخش 6.2، Activity Diagram را مدل گرافیکی جریان فعالیت‌ها در Use Case تعریف می‌کند که رویدادها و Inquiryهای بعدی از آن استخراج می‌شوند.

### Glossary

- **Use case**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Activity Diagram**: Inquiry or work item specified by Table 1.
- **Activity Diagram**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Use case | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Activity Diagram | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The notation, modeling standard, and minimum content of an Activity Diagram are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 8 — Required Information

### Table 1 record

| Field | Article value |
|---|---|
| Event | Object Action (Requirements) |
| Reaction | Create |
| Inquiry | Required information |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.1.1 |
| PBI/SBI | Required information |

### English

Inserts a Required Information inquiry under the Requirements branch of an Object Action. The worked example creates such an Object Action when a required form or information item is unavailable.

### ترجمه فارسی

Inquiry از نوع Required Information را در شاخه Requirements مربوط به Object Action درج می‌کند. مثال مقاله چنین Object Actionای را هنگامی ایجاد می‌کند که فرم یا اطلاعات موردنیاز موجود نباشد.

### Glossary

- **Object Action (Requirements)**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Required information**: Inquiry or work item specified by Table 1.
- **Required information**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Object Action (Requirements) | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Required information | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.1.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- A formal schema and a complete distinction between Required Information and Requirement are not given.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 9 — Actor for Required Information

### Table 1 record

| Field | Article value |
|---|---|
| Event | Required information |
| Reaction | Create |
| Inquiry | Actor (Requirements) |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | PB |
| RP | X.1.1.2 |
| PBI/SBI | Actor |

### English

Creates an Actor inquiry associated with Required Information. In the example, a required form leads to an Actor inquiry; an external actor such as a customer is added if not already defined.

### ترجمه فارسی

Inquiry از نوع Actor (Requirements) را برای Required Information ایجاد می‌کند. در مثال، فرم موردنیاز به Inquiry از نوع Actor منجر می‌شود و اگر Actor خارجی مانند مشتری تعریف نشده باشد، افزوده می‌شود.

### Glossary

- **Required information**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Actor (Requirements)**: Inquiry or work item specified by Table 1.
- **Actor**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Required information | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Actor (Requirements) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.1.2 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The Actor classification model and selection-versus-creation criteria are not fully specified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 10 — Actor Introduction

### Table 1 record

| Field | Article value |
|---|---|
| Event | Actor (Required information) |
| Reaction | Design |
| Inquiry | Actor (Requirements) |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | PB |
| RP | X.1.1.2 |
| PBI/SBI | Actor Introduction |

### English

Updates the Actor-related inquiry from Ready to Completed through Design. Table 1 names the work item Actor Introduction but Section 6 does not describe its detailed procedure.

### ترجمه فارسی

Inquiry مرتبط با Actor را از Ready به Completed تغییر می‌دهد. جدول قلم کاری را Actor Introduction می‌نامد، اما بخش 6 روش جزئی آن را شرح نمی‌دهد.

### Glossary

- **Actor (Required information)**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Actor (Requirements)**: Inquiry or work item specified by Table 1.
- **Actor Introduction**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Actor (Required information) | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Actor (Requirements) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.1.2 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Actor Introduction, its deliverable, and its completion criteria are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 11 — Input Report

### Table 1 record

| Field | Article value |
|---|---|
| Event | Required information |
| Reaction | Design |
| Inquiry | Required information |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.1.1 |
| PBI/SBI | Input Report |

### English

Completes the design of a Required Information inquiry and names the resulting SB work item Input Report. The article's examples mention forms and data but do not define this report format.

### ترجمه فارسی

طراحی Inquiry از نوع Required Information را تکمیل و قلم حاصل در SB را Input Report می‌نامد. مثال‌های مقاله فرم و داده را ذکر می‌کنند، اما قالب این گزارش را تعریف نمی‌کنند.

### Glossary

- **Required information**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Required information**: Inquiry or work item specified by Table 1.
- **Input Report**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Required information | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Required information | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.1.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The structure, content, validation criteria, and audience of Input Report are unspecified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 12 — Required Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Object Action (Requirements) |
| Reaction | Create |
| Inquiry | Required object |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.2 |
| PBI/SBI | Required object |

### English

Inserts a Required Object inquiry under Requirements. The worked example identifies objects such as customer profile data or an advertising contract needed by a Use Case.

### ترجمه فارسی

Inquiry از نوع Required Object را در شاخه Requirements درج می‌کند. مثال مقاله اشیایی مانند داده پروفایل مشتری یا قرارداد تبلیغات را که Use Case به آن نیاز دارد شناسایی می‌کند.

### Glossary

- **Object Action (Requirements)**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Required object**: Inquiry or work item specified by Table 1.
- **Required object**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Object Action (Requirements) | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Required object | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.2 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The boundary between Required Object and Required Information and the object-identification criteria are not fully formalized.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 13 — Class for Required Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Required object |
| Reaction | Create |
| Inquiry | Class (Required Object) |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | PB |
| RP | X.1.2.1 |
| PBI/SBI | Class |

### English

Creates a Class inquiry for a Required Object and inserts it into PB. Section 6.2 lists Class Diagram design as an inquiry; the example shows a required object leading to a Class such as Customer.

### ترجمه فارسی

برای Required Object، Inquiry از نوع Class ایجاد و در PB درج می‌کند. بخش 6.2 طراحی Class Diagram را Inquiry می‌داند؛ مثال نیز تبدیل Required Object به کلاسی مانند Customer را نشان می‌دهد.

### Glossary

- **Required object**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Class (Required Object)**: Inquiry or work item specified by Table 1.
- **Class**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Required object | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Class (Required Object) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.2.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The article does not specify when to reuse an existing Class or create a new one.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 15 — Design Class for Required Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Class (Required Object) |
| Reaction | Design |
| Inquiry | Class (Required Object) |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | PB |
| RP | X.1.2.1 |
| PBI/SBI | Class |

### English

Updates the Class inquiry for a Required Object from Ready to Completed through Design. Class modeling is identified as an inquiry used to describe system objects.

### ترجمه فارسی

Inquiry مربوط به Class برای Required Object را با Design از Ready به Completed تغییر می‌دهد. مدل‌سازی Class یکی از Inquiryهای توصیف اشیای سیستم معرفی شده است.

### Glossary

- **Class (Required Object)**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Class (Required Object)**: Inquiry or work item specified by Table 1.
- **Class**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Class (Required Object) | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Class (Required Object) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.2.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Class-design completion criteria, required attributes/operations, and review procedure are unspecified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 16 — Class Diagram

### Table 1 record

| Field | Article value |
|---|---|
| Event | Required object |
| Reaction | Create |
| Inquiry | Required object |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.2 |
| PBI/SBI | Class Diagram |

### English

Updates the Required Object inquiry from Ready to Completed and identifies the work item as Class Diagram in SB. Section 6.2 lists Class Diagram design as an inquiry.

### ترجمه فارسی

Inquiry مربوط به Required Object را از Ready به Completed تغییر می‌دهد و قلم حاصل را Class Diagram در SB می‌نامد. بخش 6.2 طراحی Class Diagram را Inquiry می‌داند.

### Glossary

- **Required object**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Required object**: Inquiry or work item specified by Table 1.
- **Class Diagram**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Required object | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Required object | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.2 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The table uses Required Object for Event and Inquiry while naming Class Diagram as the work item; exact semantics are not explained.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 17 — Produced Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Object Action (Products) |
| Reaction | Create |
| Inquiry | Produced Object |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.3 |
| PBI/SBI | Produced Object |

### English

Inserts a Produced Object inquiry under Products. Section 6.2 explains that Products are data created or changed by a Use Case for use by other Use Cases.

### ترجمه فارسی

Inquiry از نوع Produced Object را در شاخه Products درج می‌کند. بخش 6.2 می‌گوید Product داده‌ای است که یک Use Case برای استفاده Use Caseهای دیگر ایجاد یا تغییر می‌دهد.

### Glossary

- **Object Action (Products)**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Produced Object**: Inquiry or work item specified by Table 1.
- **Produced Object**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Object Action (Products) | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Produced Object | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.3 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- A complete classification or lifecycle for Produced Objects is not provided.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 18 — Class for Produced Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Produced Object |
| Reaction | Create |
| Inquiry | Class (Produced Object) |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | PB |
| RP | X.1.3.1 |
| PBI/SBI | Class |

### English

Creates a Class inquiry for a Produced Object and inserts it into PB. The worked example describes a produced object leading to a Class inquiry and corresponding Class work item.

### ترجمه فارسی

برای Produced Object، Inquiry از نوع Class ایجاد و در PB درج می‌کند. مثال مقاله نشان می‌دهد شیء تولیدشده به Inquiry و قلم کاری Class منجر می‌شود.

### Glossary

- **Produced Object**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Class (Produced Object)**: Inquiry or work item specified by Table 1.
- **Class**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Produced Object | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Class (Produced Object) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.3.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Criteria for reusing an existing Class or creating a new one are not specified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 20 — Design Class for Produced Object

### Table 1 record

| Field | Article value |
|---|---|
| Event | Class (Produced Object) |
| Reaction | Design |
| Inquiry | Class (Produced Object) |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.3.1 |
| PBI/SBI | Class Diagram |

### English

Completes the design of the Class associated with a Produced Object and names the result Class Diagram in SB. Section 6.2 identifies Class Diagram design as an inquiry.

### ترجمه فارسی

طراحی Class مرتبط با Produced Object را تکمیل و خروجی را Class Diagram در SB معرفی می‌کند. بخش 6.2 طراحی Class Diagram را Inquiry می‌داند.

### Glossary

- **Class (Produced Object)**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Class (Produced Object)**: Inquiry or work item specified by Table 1.
- **Class Diagram**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Class (Produced Object) | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Class (Produced Object) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.3.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The article does not describe a separate design method for Classes of Produced Objects.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 21 — Object Action Diagram

### Table 1 record

| Field | Article value |
|---|---|
| Event | Produced Object |
| Reaction | Design |
| Inquiry | Produced Object |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.3 |
| PBI/SBI | Object Action Diagram |

### English

Updates Produced Object from Ready to Completed and names the output Object Action Diagram. The article describes Object-Action as a graphical representation of objects and their actions.

### ترجمه فارسی

Produced Object را از Ready به Completed تغییر می‌دهد و خروجی را Object Action Diagram می‌نامد. مقاله Object-Action را نمایش گرافیکی اشیا و فعالیت‌های آن‌ها معرفی می‌کند.

### Glossary

- **Produced Object**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Produced Object**: Inquiry or work item specified by Table 1.
- **Object Action Diagram**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Produced Object | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Produced Object | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.3 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- A formal notation and full distinction from Activity Diagram are not provided.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 22 — Output

### Table 1 record

| Field | Article value |
|---|---|
| Event | Object Action (Products) |
| Reaction | Create |
| Inquiry | Output |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.4 |
| PBI/SBI | Output |

### English

Inserts an Output inquiry under Products. The worked example identifies an invoice as an Output and explains that it can lead to an Actor inquiry to identify its recipient.

### ترجمه فارسی

Inquiry از نوع Output را در شاخه Products درج می‌کند. مثال مقاله فاکتور را Output می‌داند و می‌گوید برای شناسایی دریافت‌کننده ممکن است Inquiry از نوع Actor لازم شود.

### Glossary

- **Object Action (Products)**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Output**: Inquiry or work item specified by Table 1.
- **Output**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Object Action (Products) | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Output | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.4 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The article does not fully distinguish Output from Produced Object or define output acceptance/format rules.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 23 — Actor for Output

### Table 1 record

| Field | Article value |
|---|---|
| Event | Output |
| Reaction | Create |
| Inquiry | Actor (Products) |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | PB |
| RP | X.1.4.1 |
| PBI/SBI | Actor |

### English

Creates an Actor inquiry associated with an Output. In the example, an invoice requires identifying the customer as actor/recipient; an already-defined customer can be selected.

### ترجمه فارسی

Inquiry از نوع Actor (Products) را برای Output ایجاد می‌کند. در مثال، فاکتور نیازمند شناسایی مشتری به‌عنوان Actor یا دریافت‌کننده است؛ مشتری تعریف‌شده را می‌توان انتخاب کرد.

### Glossary

- **Output**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Actor (Products)**: Inquiry or work item specified by Table 1.
- **Actor**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Output | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Actor (Products) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | PB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.4.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Selection criteria, uniqueness rules, and lifecycle for an Actor associated with an Output are not fully specified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 24 — Actor Introduction for Products

### Table 1 record

| Field | Article value |
|---|---|
| Event | Actor (Products) |
| Reaction | Design |
| Inquiry | Actor (Products) |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.4.1 |
| PBI/SBI | Actor Introduction |

### English

Completes the design of an Actor associated with Products. Table 1 names the work item Actor Introduction; the example indicates an existing customer can be selected as actor for an output.

### ترجمه فارسی

طراحی Actor مرتبط با Products را تکمیل می‌کند. جدول قلم را Actor Introduction می‌نامد؛ مثال نشان می‌دهد مشتری موجود می‌تواند Actor یک خروجی باشد.

### Glossary

- **Actor (Products)**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Actor (Products)**: Inquiry or work item specified by Table 1.
- **Actor Introduction**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Actor (Products) | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Actor (Products) | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.4.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- The Actor Introduction deliverable and its design/completion criteria are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 25 — Output Report

### Table 1 record

| Field | Article value |
|---|---|
| Event | Output |
| Reaction | Design |
| Inquiry | Output |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.4.2 |
| PBI/SBI | Output Report |

### English

Updates Output from Ready to Completed through Design and names the result Output Report in SB. The example identifies an invoice as an Output but does not describe the report structure.

### ترجمه فارسی

Output را با Design از Ready به Completed تغییر می‌دهد و خروجی را Output Report در SB می‌نامد. مثال فاکتور را Output معرفی می‌کند، اما ساختار گزارش را شرح نمی‌دهد.

### Glossary

- **Output**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Output**: Inquiry or work item specified by Table 1.
- **Output Report**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Output | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Output | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.4.2 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Contents, format, validation rules, and audience of Output Report are unspecified.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 26 — Object Action Diagram

### Table 1 record

| Field | Article value |
|---|---|
| Event | Object Action |
| Reaction | Design |
| Inquiry | Object Action |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.4 |
| PBI/SBI | Object Action Diagram |

### English

Completes the design of Object Action. The article describes Object-Action as a graphical representation of objects and their actions and lists it as an inquiry used to model a Use Case.

### ترجمه فارسی

طراحی Object Action را تکمیل می‌کند. مقاله Object-Action را نمایش گرافیکی اشیا و فعالیت‌های آن‌ها می‌داند و آن را Inquiry مدل‌سازی Use Case معرفی می‌کند.

### Glossary

- **Object Action**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Object Action**: Inquiry or work item specified by Table 1.
- **Object Action Diagram**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Object Action | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Object Action | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.4 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Diagram notation and its exact relationship with Activity Diagram and Class Diagram are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 27 — Include

### Table 1 record

| Field | Article value |
|---|---|
| Event | Activity Diagram |
| Reaction | Create |
| Inquiry | Include |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.5 |
| PBI/SBI | Include |

### English

Inserts an Include inquiry derived from Activity Diagram into SB. Section 6.2 says inquiries are generated while the Activity Diagram is designed but does not define Include specifically.

### ترجمه فارسی

Inquiry از نوع Include را که از Activity Diagram استخراج شده در SB درج می‌کند. بخش 6.2 می‌گوید هنگام طراحی Activity Diagram، Inquiry تولید می‌شود، اما Include را به‌طور خاص تعریف نمی‌کند.

### Glossary

- **Activity Diagram**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Include**: Inquiry or work item specified by Table 1.
- **Include**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Activity Diagram | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Include | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.5 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Meaning and creation criteria of Include are not defined in Section 6; external terminology research remains pending.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 29 — Extend

### Table 1 record

| Field | Article value |
|---|---|
| Event | Activity Diagram |
| Reaction | Create |
| Inquiry | Extend |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.5.1 |
| PBI/SBI | Extend |

### English

Inserts an Extend inquiry derived from Activity Diagram into SB. The article says Activity Diagram generates inquiries during Elaboration but does not explain Extend specifically.

### ترجمه فارسی

Inquiry از نوع Extend را که از Activity Diagram استخراج شده در SB درج می‌کند. مقاله می‌گوید Activity Diagram در Elaboration، Inquiry تولید می‌کند، اما Extend را توضیح نمی‌دهد.

### Glossary

- **Activity Diagram**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Extend**: Inquiry or work item specified by Table 1.
- **Extend**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Activity Diagram | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Extend | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.5.1 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Meaning and creation criteria of Extend are not defined in Section 6; external terminology research remains pending.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 31 — Decision Point

### Table 1 record

| Field | Article value |
|---|---|
| Event | Activity Diagram |
| Reaction | Create |
| Inquiry | Decision point |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | X.1.6 |
| PBI/SBI | Decision point |

### English

Inserts a Decision Point inquiry from Activity Diagram into SB. The article identifies Activity Diagrams as models of action flows but does not elaborate this row's decision logic.

### ترجمه فارسی

Inquiry از نوع Decision Point را از Activity Diagram در SB درج می‌کند. مقاله Activity Diagram را مدل جریان فعالیت‌ها می‌داند، اما منطق تصمیم این سطر را شرح نمی‌دهد.

### Glossary

- **Activity Diagram**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Decision point**: Inquiry or work item specified by Table 1.
- **Decision point**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Activity Diagram | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Decision point | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | X.1.6 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Decision-point structure, branch conditions, guard expressions, and Decision Matrix rules are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 32 — Decision Matrix

### Table 1 record

| Field | Article value |
|---|---|
| Event | Decision point |
| Reaction | Design |
| Inquiry | Decision point |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.6 |
| PBI/SBI | Decision Matrix |

### English

Completes the design of a Decision Point inquiry and names the resulting artifact Decision Matrix. Section 6.2.1 discusses Condition Tables but does not equate Decision Matrix with Condition Table.

### ترجمه فارسی

طراحی Inquiry مربوط به Decision Point را تکمیل و خروجی را Decision Matrix معرفی می‌کند. بخش 6.2.1 درباره Condition Table توضیح می‌دهد، اما آن را معادل Decision Matrix نمی‌داند.

### Glossary

- **Decision point**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Decision point**: Inquiry or work item specified by Table 1.
- **Decision Matrix**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Decision point | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Decision point | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.6 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Decision Matrix and its relationship to Condition Table are not defined; keep these terms distinct.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 33 — Condition Table

### Table 1 record

| Field | Article value |
|---|---|
| Event | Activity Diagram |
| Reaction | Create |
| Inquiry | Condition Table |
| Action | Insert |
| Start State | Null |
| Final State | Ready |
| Backlog | SB |
| RP | — |
| PBI/SBI | Condition Table |

### English

Section 6.2.1 says Condition Table controls input acceptance and automatic final-state changes. It lists Class, Trigger event, Order, Start status, Final state, Trimming time, and Validation Contract; it also contributes to data-security requirements.

### ترجمه فارسی

بخش 6.2.1 می‌گوید Condition Table پذیرش ورودی و تغییر خودکار وضعیت نهایی را کنترل می‌کند. فیلدهای Class، Trigger event، Order، Start status، Final state، Trimming time و Validation Contract را برمی‌شمارد و نقش آن را در امنیت داده بیان می‌کند.

### Glossary

- **Activity Diagram**: Event label in the lifecycle rule.
- **Create**: Reaction label recorded for this row.
- **Condition Table**: Inquiry or work item specified by Table 1.
- **Condition Table**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Activity Diagram | رویداد ثبت‌شده در جدول |
| Reaction | Create | واکنش ثبت‌شده در جدول |
| Inquiry | Condition Table | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Insert | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Null | وضعیت آغازین |
| Final State | Ready | وضعیت نهایی |
| RP | — | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- RP is not specified in the table row. Full schema and execution semantics are not completely formalized.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

---

## Row 34 — Condition Table Report

### Table 1 record

| Field | Article value |
|---|---|
| Event | Condition Table |
| Reaction | Design |
| Inquiry | Condition Table |
| Action | Update |
| Start State | Ready |
| Final State | Completed |
| Backlog | SB |
| RP | X.1.7 |
| PBI/SBI | Condition Table Report |

### English

Completes the design of the Condition Table inquiry and names the resulting artifact Condition Table Report in SB. Section 6.2.1 explains Condition Table's purpose and fields, not the report layout or generation process.

### ترجمه فارسی

طراحی Inquiry مربوط به Condition Table را تکمیل و خروجی را Condition Table Report در SB معرفی می‌کند. بخش 6.2.1 هدف و فیلدهای Condition Table را توضیح می‌دهد، اما قالب گزارش یا فرایند تولید آن را شرح نمی‌دهد.

### Glossary

- **Condition Table**: Event label in the lifecycle rule.
- **Design**: Reaction label recorded for this row.
- **Condition Table**: Inquiry or work item specified by Table 1.
- **Condition Table Report**: PBI/SBI label shown in the source table.

### Terminology table

| Term | Definition supported by the article | معادل / توضیح فارسی |
|---|---|---|
| Event | Condition Table | رویداد ثبت‌شده در جدول |
| Reaction | Design | واکنش ثبت‌شده در جدول |
| Inquiry | Condition Table | پرسش یا قلم کاری مشخص‌شده در جدول |
| Action | Update | عملیات درج یا به‌روزرسانی |
| Backlog | SB | محل ثبت کار طبق نسخه(های) منبع |
| Start State | Ready | وضعیت آغازین |
| Final State | Completed | وضعیت نهایی |
| RP | X.1.7 | اولویت نیازمندی طبق نمادگذاری مقاله |

### Unresolved Terminology

- Contents, format, audience, and generation procedure of Condition Table Report are not defined.

### Methodology reference

- Table 1, printed page 13.
- Supporting narrative, where available: Section 6.1–6.2.1, printed pages 8–10. Where no row-specific explanation is present, Table 1 is the direct evidence.
- This guidance explains the source row; it does not override the structured database fields.

## Editorial notes

1. Row 4 uses the user-approved canonical Backlog value SB. The DOCX's PB entry remains a documented source discrepancy and must not override this decision.
2. ELB, Actor Introduction, Input Report, Include, Extend, Decision Matrix, and Condition Table Report are not all fully defined in Section 6 and remain unresolved where indicated.
3. For rows described only by Table 1, the text is a controlled explanation of the listed event, inquiry, action, and state transition—not an invented business rule.
4. Structured columns in pulsar.table_1 remain authoritative for deterministic matching and execution. This Markdown is explanatory guidance only.
