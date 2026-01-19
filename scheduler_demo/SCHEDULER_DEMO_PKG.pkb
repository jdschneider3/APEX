create or replace package body scheduler_demo_pkg is
  
  parameter_exception exception;
  c_batch_apex_coll_name constant varchar2(30) := 'F120_BATCHSEQ';
  c_shift_apex_coll_name constant varchar2(30) := 'F120_SHIFT';

  c_batch_ac_new_plan_start_date_attr constant number := 3; --apex_collections.d003 (batch_new_plan_start_date)
  c_batch_ac_new_plan_end_date_attr constant number := 4; --apex_collections.d004 (batch_new_plan_end_date)

  cursor c_batches is
    select xbs.seq_id,
           xbs.batch_id,
           xbs.batch_no,
           xbs.batch_status,
           xbs.item_no,
           xbs.item_description,
           xbs.case_count,
           xbs.batch_orig_plan_start_date,
           xbs.batch_orig_plan_end_date,
           xbs.batch_new_plan_start_date,
           xbs.batch_new_plan_end_date,
           xbs.batch_run_length_hrs
      from scheduler_demo_b_seq_coll_v xbs
     order by xbs.seq_id;


  -----------------------------------------------------------------------------
  --  function  hrs_mins_display
  -----------------------------------------------------------------------------
  function hrs_mins_display(in_duration_in_hrs in number) return varchar2 is
    l_mins number := 0;
    get_out exception;
  begin

    if in_duration_in_hrs is null or in_duration_in_hrs < 0 then
      raise get_out;
    end if;

    l_mins := ceil(in_duration_in_hrs * 60); --round up to the nearest minute

    return to_char(floor(l_mins/60))||' hr '||to_char(mod(l_mins,60))||' min';

  exception
    when get_out then
      return null;
  end hrs_mins_display;

  -----------------------------------------------------------------------------
  --  procedure  build_fwd_sched_apex_coll
  -----------------------------------------------------------------------------
  procedure build_fwd_sched_apex_coll(in_line_id in lines.line_id%type,
                                      in_date_from in date, 
                                      in_date_to in date,
                                      in_include_wip in varchar2 default 'N') is
  begin

    --validate parameters
    if in_line_id is null or in_date_from is null or in_date_to is null then
      raise parameter_exception;
    end if;

    --build batches collection
    apex_collection.create_or_truncate_collection(p_collection_name => c_batch_apex_coll_name);

    for i in (select xv.line_id,
                     xv.line_code,
                     xv.batch_id, 
                     xv.batch_no,
                     xv.batch_status,
                     xv.item_no,
                     xv.item_description,
                     xv.case_count, 
                     xv.plan_start_date,
                     xv.plan_cmplt_date,
                     xv.run_length_minutes
                From scheduler_demo_batch_v xv
               where xv.line_id = in_line_id
                 and xv.plan_start_date between in_date_from and in_date_to + 1 - interval '1' second
                 /* todo
                 and (
                     (nvl(in_include_wip, 'N') = 'N' and xv.batch_status != 'WIP')
                     or
                     (nvl(in_include_wip, 'N') = 'Y')
                 )
                 */
               order by xv.plan_start_date, batch_no
    ) loop

        apex_collection.add_member(p_collection_name => c_batch_apex_coll_name,
                                   p_n001 => i.batch_id,
                                   p_n002 => i.batch_no,
                                   p_c002 => i.batch_status,
                                   p_c003 => i.item_no,
                                   p_c004 => i.item_description,
                                   p_n003 => i.case_count,
                                   p_d001 => i.plan_start_date,
                                   p_d002 => i.plan_cmplt_date,
                                   p_d003 => null, --new plan start date
                                   p_d004 => null, --new plan end date
                                   p_n004 => case when i.run_length_minutes = 0 then 0 else i.run_length_minutes / 60 end);

    end loop;

    --build shifts collection
    apex_collection.create_or_truncate_collection(p_collection_name => c_shift_apex_coll_name);

    for i in (select initcap(to_char(s.shift_date, 'FMDay'))||'-'||s.shift_code as disp,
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
               where l.line_id = in_line_id
                 and s.shift_active = 'Y'
                 and s.shift_date between in_date_from - 365 and in_date_to + 365 --query 1 year forward/backward, should be a sufficient number of shifts
               order by l.line_code, s.shift_date, s.shift_start

    ) loop

        apex_collection.add_member(p_collection_name => c_shift_apex_coll_name,
                                   p_n001 => i.line_id,
                                   p_d001 => i.shift_date,
                                   p_c003 => i.shift_day,
                                   p_c004 => i.shift_code,
                                   p_c006 => i.shift_active,
                                   p_d002 => i.shift_start,
                                   p_d003 => i.shift_end);

    end loop;

  exception
    when parameter_exception then
      raise_application_error(-20001, 'All Required Parameters have not been properly entered.');

  end build_fwd_sched_apex_coll;


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_top 
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_top(in_batch_seq_id in number) is
    l_seq_id number := nvl(in_batch_seq_id, 0);
  begin

    --validate parameter
    if not(in_batch_seq_id is not null and in_batch_seq_id > 0) then
      raise parameter_exception;
    end if;

    if l_seq_id > 1 then
      while l_seq_id != 1 loop
          apex_collection.move_member_down(p_collection_name => c_batch_apex_coll_name,
                                           p_seq => l_seq_id);
          l_seq_id := l_seq_id - 1;
      end loop;
    end if;

  exception
    when parameter_exception then
      raise_application_error(-20001, 'ERROR: Input batch sequence number must be a number greater than 0.');    

  end apex_coll_batch_move_top;


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_up
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_up(in_batch_seq_id in number) is
  begin

    --validate parameter
    if not(in_batch_seq_id is not null and in_batch_seq_id > 0) then
      raise parameter_exception;
    end if;

    apex_collection.move_member_down(p_collection_name => c_batch_apex_coll_name,
                                     p_seq             => in_batch_seq_id);


  exception
    when parameter_exception then
      raise_application_error(-20001, 'ERROR: Input batch sequence number must be a number greater than 0.'); 

  end apex_coll_batch_move_up;


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_down
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_down(in_batch_seq_id in number) is
  begin

    --validate parameter
    if not(in_batch_seq_id is not null and in_batch_seq_id > 0) then
      raise parameter_exception;
    end if;

    apex_collection.move_member_up(p_collection_name => c_batch_apex_coll_name,
                                   p_seq             => in_batch_seq_id);


  exception
    when parameter_exception then
      raise_application_error(-20001, 'ERROR: Input batch sequence number must be a number greater than 0.'); 

  end apex_coll_batch_move_down;


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_bottom
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_bottom(in_batch_seq_id in number) is
    l_seq_id number := nvl(in_batch_seq_id, 0);
    l_max_seq_id number;
  begin

    --validate parameter
    if not(in_batch_seq_id is not null and in_batch_seq_id > 0) then
      raise parameter_exception;
    end if;

    select max(xbs.seq_id) into l_max_seq_id
      from scheduler_demo_b_seq_coll_v xbs;

    if l_seq_id >= 1 and l_seq_id < l_max_seq_id then
      while l_seq_id != l_max_seq_id loop
        apex_collection.move_member_up(p_collection_name => c_batch_apex_coll_name,
                                       p_seq             => l_seq_id);
        l_seq_id := l_seq_id + 1;
      end loop;
    end if;

  exception
    when parameter_exception then
      raise_application_error(-20001, 'ERROR: Input batch sequence number must be a number greater than 0.'); 

  end apex_coll_batch_move_bottom;


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_override_start_date
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_override_start_date(in_batch_seq_id in number,
                                                in_override_start_date in date) is
  begin

    --validate parameters
    if in_batch_seq_id is null or in_override_start_date is null then
      raise parameter_exception;
    end if;

    apex_collection.update_member_attribute(p_collection_name => c_batch_apex_coll_name,
                                            p_seq             => in_batch_seq_id,
                                            p_attr_number     => c_batch_ac_new_plan_start_date_attr, 
                                            p_date_value      => in_override_start_date);

  exception
    when parameter_exception then
      raise_application_error(-20001, 'All Required Parameters have not been properly entered.');

  end apex_coll_batch_override_start_date; 


  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_start_prev_end
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_start_prev_end(in_batch_seq_id in number) is

    l_prev_batch_new_plan_end_date date;

  begin

    --validate parameter
    if not(in_batch_seq_id is not null and in_batch_seq_id > 1) then
      raise parameter_exception;
    end if;

    select xbs.batch_new_plan_end_date into l_prev_batch_new_plan_end_date
      from scheduler_demo_b_seq_coll_v xbs
     where xbs.seq_id = in_batch_seq_id - 1;

    apex_coll_batch_override_start_date(in_batch_seq_id => in_batch_seq_id,
                                        in_override_start_date => l_prev_batch_new_plan_end_date);

  exception
    when parameter_exception then
      raise_application_error(-20001, 'ERROR: Input batch sequence number must be a number greater than 1.'); 

  end apex_coll_batch_start_prev_end;


  -----------------------------------------------------------------------------
  --  procedure  apex_fwd_schedule_coll_batches
  -----------------------------------------------------------------------------
  procedure apex_fwd_schedule_coll_batches is

    cursor c_shift_fwd(in_date in date) is
      select xps.seq_id,
             xps.line_id,
             xps.shift_date,
             xps.shift_day,
             xps.shift_code,
             xps.active,
             xps.shift_start,
             xps.shift_end
      from scheduler_demo_shift_coll_v xps
      where in_date < shift_end
      order by shift_start;

    fwd_schedule_shift_fetch_exception exception;

    r_shift_fwd c_shift_fwd%rowtype;

    l_batch_start date;
    l_batch_end date;
    l_batch_mins number;
    l_remaining_batch_mins number;

  begin

    --forward schedule each batch
    for batch in c_batches loop

      l_batch_start := nvl(batch.batch_new_plan_start_date, trunc(batch.batch_orig_plan_start_date, 'MI')); --initially set to original planned start date truncated to the minute

      --update batch.batch_new_plan_start_date in the apex_collection
      apex_collection.update_member_attribute(p_collection_name => c_batch_apex_coll_name,
                                              p_seq             => batch.seq_id,
                                              p_attr_number     => c_batch_ac_new_plan_start_date_attr,
                                              p_date_value      => l_batch_start);

      l_batch_mins := ceil(batch.batch_run_length_hrs * 60); --round up to the nearest minute
      l_remaining_batch_mins := l_batch_mins;

      open c_shift_fwd(l_batch_start);
      while l_remaining_batch_mins != 0 loop

        fetch c_shift_fwd into r_shift_fwd;
        if c_shift_fwd%notfound then
          close c_shift_fwd;
          raise fwd_schedule_shift_fetch_exception;
        end if;

        if greatest(l_batch_start, r_shift_fwd.shift_start) + (l_remaining_batch_mins/1440) <= r_shift_fwd.shift_end then

          l_batch_end := greatest(l_batch_start, r_shift_fwd.shift_start) + (l_remaining_batch_mins/1440);

          --update batch.batch_new_plan_end_date in the apex_collection
          apex_collection.update_member_attribute(p_collection_name => c_batch_apex_coll_name,
                                                  p_seq             => batch.seq_id,
                                                  p_attr_number     => c_batch_ac_new_plan_end_date_attr, 
                                                  p_date_value      => l_batch_end);

          l_remaining_batch_mins := 0;

        else

          l_remaining_batch_mins := l_remaining_batch_mins - ((r_shift_fwd.shift_end - greatest(l_batch_start, r_shift_fwd.shift_start)) * 1440);

        end if;

      end loop;
      close c_shift_fwd;

    end loop;

  exception
    when parameter_exception then
      raise_application_error(-20001, 'All Required Parameters have not been properly entered.');
    when fwd_schedule_shift_fetch_exception then 
      raise_application_error(-20002, 'Ran out of shifts to fetch during forward scheduling.');
  end apex_fwd_Schedule_coll_batches;


  -----------------------------------------------------------------------------
  --  function  apex_coll_verify_fwd_schedule
  -----------------------------------------------------------------------------
  procedure apex_coll_verify_fwd_schedule is

    batch_start_before_end_exception exception;

    r_batches c_batches%rowtype;
    type rc_batches is table of r_batches%type;
    rcc_batches rc_batches;

  begin

    open c_batches;
    fetch c_batches bulk collect into rcc_batches; 
    close c_batches;

    for i in rcc_batches.first..rcc_batches.last loop

      --ensure batch starts before it ends    
      if not(rcc_batches(i).batch_new_plan_start_date < rcc_batches(i).batch_new_plan_end_date) then
        raise batch_start_before_end_exception;
      end if;

    end loop;

  exception
    when batch_start_before_end_exception then
      raise_application_error(-20004, 'Invalid Batch Definition Detected - All batches must start before they end');

  end apex_coll_verify_fwd_schedule;


  -----------------------------------------------------------------------------
  --  procedure  apex_apply_fwd_schedule_ace
  -----------------------------------------------------------------------------
  procedure apex_apply_fwd_schedule_ace(in_debug in varchar2) is
  begin
    null;
  end apex_apply_fwd_schedule_ace;

  -----------------------------------------------------------------------------
  --  procedure  apex_apply_fwd_schedule_ace (overload)
  -----------------------------------------------------------------------------
  procedure apex_apply_fwd_schedule_ace is
  begin
    apex_apply_fwd_schedule_ace(in_debug => 'N');
  end apex_apply_fwd_schedule_ace;

end scheduler_demo_pkg;