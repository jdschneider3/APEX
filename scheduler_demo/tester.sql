select trunc(sysdate, 'IW') from dual;


with
  q_gantt_start_date as ( --note should only return 1 row!
  select min(b.batch_new_plan_start_date) - 1 as gantt_start_date
    from scheduler_demo_b_seq_coll_v b
),q_gantt_end_date as ( --note should only return 1 row!
  select max(b.batch_new_plan_end_date) + 1 as gantt_end_date
    from scheduler_demo_b_seq_coll_v b
),batches as (
    select b.seq_id||' - '||b.batch_no as disp,
           b.seq_id,
           b.batch_id,
           b.batch_no,
           b.item_no,
           b.item_description,
           b.case_count,
           b.batch_new_plan_start_date,
           b.batch_new_plan_end_date,
           b.batch_run_length_hrs
    from scheduler_demo_b_seq_coll_v b
    union all
    --want to see batches that we are not working on (not in APEX collection) but within the gantt date range
    select to_char(xbs.batch_no) as disp,
           null as seq_id,
           xbs.batch_id,
           xbs.batch_no,
           xbs.item_no,
           xbs.item_description,
           xbs.case_count,
           xbs.plan_start_date as batch_new_plan_start_date,
           xbs.plan_cmplt_date as batch_new_plan_end_date,
           xbs.run_length as run_length_hrs
    from scheduler_demo_batch_v xbs
    join q_gantt_start_date gs on 1=1
    join q_gantt_end_date ge on 1=1 
   where line_id = :P20_LINE_ID 
     and (
          (trunc(xbs.plan_start_date) between gs.gantt_start_date and ge.gantt_end_date + 1)
          or
          (trunc(xbs.plan_cmplt_date) between gs.gantt_start_date and ge.gantt_end_date + 1)
        )
     and xbs.batch_id not in (select b.batch_id 
                                from scheduler_demo_b_seq_coll_v b)
), shifts as (
    select s.shift_day||'-'||s.shift_code||' '||to_char(s.shift_start, 'HH24:MI')||'-'||to_char(s.shift_end, 'HH24:MI')||
           case when trunc(shift_end) - trunc(shift_start) != 0 then '+'||to_char(trunc(shift_end) - trunc(shift_start)) else null end as disp,
        s.line_id,
        s.shift_date,
        s.shift_day,
        s.shift_code,
        s.active,
        s.shift_start,
        s.shift_end
    from scheduler_demo_shift_coll_v s
    join q_gantt_start_date gs on 1=1
    join q_gantt_end_date ge on 1=1
    where (s.shift_start between gs.gantt_start_date and ge.gantt_end_date
           or
           s.shift_end between gs.gantt_start_date and ge.gantt_end_date) --save some JET chart processing time by reducing the # of rows coming back to only what is necessary
)
select x.parent_task_id,
       x.task_name,
       x.task_id,
       x.task_color,
       x.task_start_date,
       x.task_end_date,
       x.status,
       (select gs.gantt_start_date from q_gantt_start_date gs) as gantt_start_date,
       (select ge.gantt_end_date from q_gantt_end_date ge) as gantt_end_date
from (
--shift parent task
select null as parent_task_id,
       'Shifts' as task_name, --in_line
       'SHIFTS' as task_id,
       null as task_color,
       null as task_start_date,
       null as task_end_date,
       1 as status
from dual
union all
--shift tasks
select 'SHIFTS' as parent_task_id,
       shifts.disp as task_name,
       to_char(shifts.shift_date)||'-'||to_char(shifts.shift_code)||'-'||to_char(shifts.shift_start, 'HH24:MI')||'-'||to_char(shifts.shift_end, 'HH24:MI') as task_id, --do this to make task_id unique, ex: when shift definition contains multiple intervals
       'p20_gantt_shift_'||case when shifts.shift_code = 'D' then 1 else 2 end as task_color, --todo used to be shifts.shift_num 
       shifts.shift_start as task_start_date,
       shifts.shift_end as task_end_date,
       1 as status
from shifts
union all
--batch parent task
select null as parent_task_id,
       'Batches' as task_name, --in_line
       'BATCHES' as task_id,
       null as task_color,
       null as task_start_date,
       null as task_end_date,
       1 as status
from dual
union all
--batch tasks
select 'BATCHES' as parent_task_id,
       batches.disp as task_name,
       to_char(batches.batch_id) as task_id,
       case when batches.seq_id is not null 
            then 'p20_gantt_batch_new'
            else 'p20_gantt_batch_disp' end as task_color, 
       batches.batch_new_plan_start_date as task_start_date,
       batches.batch_new_plan_end_date as task_end_date,
       1 as status
from batches
) x;


select *
from lines;

select *
from scheduler_demo_batch_v;


select initcap(to_char(s.shift_date, 'FMDay'))||'-'||s.shift_code as disp,
                     l.line_id,
                     l.line_code,
                     s.shift_date,
                     initcap(to_char(s.shift_date, 'FMDay')) as shift_day,
                     s.shift_code,
                     s.shift_active,
                     s.shift_start,
                     s.shift_end
                from shifts s
                join lines l on s.line_id = l.line_id
               where l.line_id = :in_line_id
                 and s.shift_active = 'Y'
                 and s.shift_date between to_date(:in_date_from, 'DD-MON-YYYY') - 365 and to_date(:in_date_to, 'DD-MON-YYYY') + 365 --query 1 year forward/backward, should be a sufficient number of shifts
               order by l.line_code, s.shift_date, s.shift_start

