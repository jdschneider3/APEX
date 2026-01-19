--Clear data
delete from shifts where 1=1;
delete from batch_steps where 1=1;
delete from batches where 1=1;
delete from lines where 1=1;
delete from items where 1=1;


--Load Items
insert into items (item_no, item_description) values ('ITEM001', 'Whiskey 1.75L Glass');
insert into items (item_no, item_description) values ('ITEM002', 'Vodka 1.0L PET');
insert into items (item_no, item_description) values ('ITEM003', 'Tequila 750ml Decorated Glass');

--Load Lines
insert into lines (line_code, line_description) values ('A', 'A Line - Bottling');

--Load Shifts
-- Mon-Fri, Day shift - 9am-5pm)
declare
  l_line_id number;
  l_monday date;
begin
  
  --get line
  select l.line_id into l_line_id 
    from lines l
   where l.line_code = 'A';
  
  
  for w in 0..4 loop
  
    --get this week's Monday
    select trunc(sysdate, 'IW') + (7 * w) into l_monday
    from dual;
    
    for d in 0..4 loop  -- Monday to Friday
      insert into shifts(line_id,
                        shift_date,
                        shift_code,
                        shift_start,
                        shift_end)
      values(l_line_id,
             trunc(l_monday + d, 'DD'),
             'D',
             trunc(l_monday + d, 'DD') + interval '9' hour,
             trunc(l_monday + d, 'DD') + interval '17' hour
      );
    end loop;
    
  end loop;
  
end;
/

--Load Batches 
-- Two batches per day, sample)
declare

  l_line_id number;
  l_item_id1 number;
  l_item_id2 number;
  l_monday date;

begin

  select line_id into l_line_id from lines where line_code = 'A';
  select item_id into l_item_id1 from items where item_no = 'ITEM001';
  select item_id into l_item_id2 from items where item_no = 'ITEM002';

  --get this week's Monday
  select trunc(sysdate, 'IW') into l_monday
  from dual;

  for d in 0..4 loop  -- Mon-Fri
    -- Batch 1
    insert into batches (batch_no, line_id, batch_status, plan_start_date, plan_cmplt_date,
                         actual_start_date, actual_cmplt_date, item_id, tank, case_count, notes)
    values (
      1000 + d*2,  -- unique batch number
      l_line_id,
      'Planned',
      l_monday + d + interval '9' hour,
      l_monday + d + interval '13' hour,
      null,
      null,
      l_item_id1,
      'Tank 1',
      500,
      'First batch of the day'
    );

    -- Batch 2
    insert into batches (batch_no, line_id, batch_status, plan_start_date, plan_cmplt_date,
                         actual_start_date, actual_cmplt_date, item_id, tank, case_count, notes)
    values (
      1001 + d*2,
      l_line_id,
      'Planned',
      l_monday + d + interval '13' hour,
      l_monday + d + interval '17' hour,
      null,
      null,
      l_item_id2,
      'Tank 2',
      500,
      'Second batch of the day'
    );
  end loop;
end;
/


--Load Batch Steps
-- Sample steps for each batch
declare
begin
  
  for b in (select b.batch_id from batches b) loop
  
    insert into batch_steps (batch_id, step_sequence, step_description, step_duration_minutes)
    values (b.batch_id, 1, 'Setup', 90);

    insert into batch_steps (batch_id, step_sequence, step_description, step_duration_minutes)
    values (b.batch_id, 2, 'Bottle', 120);

    insert into batch_steps (batch_id, step_sequence, step_description, step_duration_minutes)
    values (b.batch_id, 3, 'Cleanup', 30);
  
  end loop;
  
end;
/

commit;
