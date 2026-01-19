drop table shifts;
drop table batch_steps;
drop table batches;
drop table lines;
drop table items;


-- ITEMS TABLE
create table items (
  item_id number generated always as identity primary key,
  item_no varchar2(30) not null unique,
  item_description varchar2(200)
);

-- LINES TABLE
create table lines (
  line_id number generated always as identity primary key,
  line_code varchar2(30) not null unique,
  line_description varchar2(200)
);

-- BATCHES TABLE
create table batches (
  batch_id number generated always as identity primary key,
  batch_no number not null unique,
  line_id number not null,
  batch_status varchar2(30),
  plan_start_date date,
  plan_cmplt_date date,
  actual_start_date date,
  actual_cmplt_date date,
  item_id number not null,
  tank varchar2(30),
  case_count number,
  notes varchar2(500),
  constraint batches_item_fk foreign key (item_id) references items(item_id),
  constraint batches_line_fk foreign key (line_id) references lines(line_id)
);

-- BATCH STEPS TABLE
create table batch_steps (
  batch_step_id number generated always as identity primary key,
  batch_id number not null,
  step_sequence number not null,
  step_description varchar2(100),
  step_duration_minutes number default 0 not null,
  constraint batch_steps_batch_fk foreign key (batch_id) references batches(batch_id)
);

-- SHIFTS TABLE
create table shifts (
  shift_id number generated always as identity primary key,
  line_id number not null,
  shift_date date not null,
  shift_code varchar2(10) not null,
  shift_active varchar2(1) default 'Y',
  shift_start date not null,
  shift_end date not null,
  constraint shifts_line_fk foreign key (line_id) references lines(line_id),
  constraint shifts_line_date_code_uk unique(line_id, shift_date, shift_code)
);