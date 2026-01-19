create or replace package scheduler_demo_pkg as

  -----------------------------------------------------------------------------
  --  function  hrs_mins_display
  --
  --  Returns batch duration in human readable Hrs/Mins format
  -----------------------------------------------------------------------------
  function hrs_mins_display(in_duration_in_hrs in number) return varchar2;

  -----------------------------------------------------------------------------
  --  procedure  build_fwd_sched_apex_coll
  --
  --  Builds the forward schedule APEX collections (shifts and batches)
  -----------------------------------------------------------------------------
  procedure build_fwd_sched_apex_coll(in_line_id in lines.line_id%type,
                                      in_date_from in date, 
                                      in_date_to in date,
                                      in_include_wip in varchar2 default 'N');

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_top
  --
  --  Moves the given batch to the top of the APEX collection
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_top(in_batch_seq_id in number); 

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_up
  --
  --  Moves the given batch up one position in the APEX collection
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_up(in_batch_seq_id in number); 

   -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_down
  --
  --  Moves the given batch down one position in the APEX collection
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_down(in_batch_seq_id in number); 

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_move_bottom
  --
  --  Moves the given batch to the bottom of the APEX collection
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_move_bottom(in_batch_seq_id in number); 

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_override_start_date
  --
  --  Performs the application of a batch start date override
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_override_start_date(in_batch_seq_id in number,
                                                in_override_start_date in date); 

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_batch_start_prev_end
  --
  --  Overrides given batch start date with previous batch end date
  -----------------------------------------------------------------------------
  procedure apex_coll_batch_start_prev_end(in_batch_seq_id in number);

  -----------------------------------------------------------------------------
  --  procedure  apex_fwd_schedule_coll_batches
  --
  --  Forward schedules each batch, calculating the end date based on runtime 
  --  accumulated on shifts
  -----------------------------------------------------------------------------
  procedure apex_fwd_schedule_coll_batches;

  -----------------------------------------------------------------------------
  --  procedure  apex_coll_verify_fwd_schedule
  --
  --  Validates the structure of the APEX collection
  -----------------------------------------------------------------------------
  procedure apex_coll_verify_fwd_schedule;

  -----------------------------------------------------------------------------
  --  procedure  apex_apply_fwd_schedule_ace
  --
  --  Applies the apex collection batch schedule to corresponding batches in ACE
  -----------------------------------------------------------------------------
  procedure apex_apply_fwd_schedule_ace(in_debug in varchar2);
  procedure apex_apply_fwd_schedule_ace;

end scheduler_demo_pkg;