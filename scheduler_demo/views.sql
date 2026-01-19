create or replace view scheduler_demo_shift_coll_v as
select ac.seq_id,
       ac.n001 as line_id,
       ac.d001 as shift_date,
       ac.c003 as shift_day,
       ac.c004 as shift_code,
       ac.c006 as active,
       ac.d002 as shift_start,
       ac.d003 as shift_end
    from apex_collections ac
   where ac.collection_name = 'F120_SHIFT';
   
create or replace view scheduler_demo_b_seq_coll_v as
select ac.seq_id,
       ac.n001 as batch_id,
       ac.n002 as batch_no,
       ac.c002 as batch_status,
       ac.c003 as item_no,
       ac.c004 as item_description,
       ac.n003 as case_count,
       ac.d001 as batch_orig_plan_start_date,
       ac.d002 as batch_orig_plan_end_date,
       ac.d003 as batch_new_plan_start_date,
       ac.d004 as batch_new_plan_end_date,
       ac.n004 as batch_run_length_hrs
    from apex_collections ac
   where ac.collection_name = 'F120_BATCHSEQ';
   
create or replace view scheduler_demo_batch_v as
select b.batch_id,
       b.batch_no,
       l.line_id,
       l.line_code,
       b.batch_status,
       b.plan_start_date,
       b.plan_cmplt_date,
       b.actual_start_date,
       b.actual_cmplt_date,
       i.item_no,
       i.item_description,
       (select sum(bs.step_duration_minutes)
          from batch_steps bs
         where bs.batch_id = b.batch_id) as run_length_minutes,
       b.tank,
       b.case_count,
       b.notes
from batches b
join items i on b.item_id = i.item_id
join lines l on b.line_id = l.line_id;