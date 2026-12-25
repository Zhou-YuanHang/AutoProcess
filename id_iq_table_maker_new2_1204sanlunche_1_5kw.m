clear all;
tic
data=[
    400	0	0	-1
    400	0	20	2.1
    400	0.7	39.9	4.7
    400	11.3	58.9	7.9
    400	17.5	78	11
    400	26.4	96.4	14.4
    400	38.9	113.5	17.9
    400	55.7	128.4	21.6
    400	70.4	143.6	25.1
    400	89.2	156.3	28.9
    400	101.9	172.1	32.4
    400	115	187.5	36.1
    400	128.6	202.6	39.6
    400	142.8	217.3	43.1
    400	157.4	231.5	46.6
    400	176.4	242.7	50
    400	192.2	255.8	53.7
    400	208.4	268.6	57.1
    400	225.1	280.9	60.6
    400	242.3	292.7	64
    400	259.8	304.1	67.4
    400	277.8	315	70.2
    400	296.2	325.4	74.2
    400	314.9	335.3	77.5
    400	334.1	344.7	80.9
    400	353.6	353.5	84.1
    400	367.7	367.6	87
    800	0	0	-1
    800	0	20	1.9
    800	0.7	39.9	4.6
    800	11.3	58.9	7.7
    800	17.5	78	10.7
    800	26.4	96.4	14
    800	38.9	113.5	17.4
    800	55.7	128.4	21.1
    800	70.4	143.6	24.6
    800	89.2	156.3	28.4
    800	101.9	172.1	31.8
    800	115	187.5	35.4
    800	128.6	202.6	38.8
    800	142.8	217.3	42.3
    800	157.4	231.5	45.9
    800	176.4	242.7	49.4
    800	192.2	255.8	53
    800	208.4	268.6	56.4
    800	225.1	280.9	59.7
    800	242.3	292.7	63.2
    800	259.8	304.1	66.6
    800	277.8	315	70
    800	296.2	325.4	73.4
    800	314.9	335.3	76.8
    800	348	359	83.1
    800	367.7	367.6	86.4
    1200	0	0	-1
    1200	0	20	1.9
    1200	0.7	39.9	4.6
    1200	11.3	58.9	7.6
    1200	17.5	78	10.6
    1200	26.4	96.4	13.8
    1200	38.9	113.5	17.3
    1200	55.7	128.4	20.9
    1200	70.4	143.6	24.5
    1200	89.2	156.3	28.2
    1200	101.9	172.1	31.6
    1200	115	187.5	35.1
    1200	128.6	202.6	38.6
    1200	142.8	217.3	42
    1200	157.4	231.5	45.5
    1200	176.4	242.7	49.1
    1200	192.2	255.8	52.5
    1200	208.4	268.6	56
    1200	225.1	280.9	59.4
    1200	242.3	292.7	62.8
    1200	259.8	304.1	66.2
    1200	277.8	315	69.6
    1200	296.2	325.4	73
    1200	314.9	335.3	76.2
    1200	348	359	82.5
    1200	367.7	367.6	85.7
    1600	0	0	-1
    1600	0	20	1.9
    1600	0.7	39.9	4.5
    1600	11.3	58.9	7.5
    1600	17.5	78	10.5
    1600	26.4	96.4	13.7
    1600	38.9	113.5	17.1
    1600	55.7	128.4	20.8
    1600	70.4	143.6	24.4
    1600	89.2	156.3	28.1
    1600	101.9	172.1	31.5
    1600	115	187.5	35.1
    1600	128.6	202.6	38.5
    1600	142.8	217.3	42
    1600	157.4	231.5	45.4
    1600	176.4	242.7	49
    1600	192.2	255.8	52.5
    1600	208.4	268.6	55.9
    1600	225.1	280.9	59.4
    1600	242.3	292.7	62.8
    1600	259.8	304.1	66.1
    1600	277.8	315	69.5
    1600	296.2	325.4	72.9
    1600	314.9	335.3	76.2
    1600	334.1	344.7	79.5
    1600	353.6	353.5	82.7
    2000	0	0	-1
    2000	0	20	1.8
    2000	0.7	39.9	4.4
    2000	11.3	58.9	7.4
    2000	17.5	78	10.4
    2000	26.4	96.4	13.6
    2000	38.9	113.5	16.9
    2000	55.7	128.4	20.6
    2000	70.4	143.6	24.1
    2000	89.2	156.3	27.9
    2000	101.9	172.1	31.3
    2000	115	187.5	34.8
    2000	128.6	202.6	38.3
    2000	142.8	217.3	41.8
    2000	157.4	231.5	45.1
    2000	176.4	242.7	48.7
    2000	190	243	50.4
    2000	210	243	52.9
    2000	230	243	55.4
    2000	250	243	57.8
    2000	270	243	60.2
    2000	290	243	62.6
    2000	310	243	65
    2000	330	243	67.2
    2000	350	243	69.5
    2000	370	244	73.4
    2000	390	244	75.5
    2000	410	244	77.5
    2000	430	244	78.7
    2000	440	244	79.6
    2400	0	0	-1
    2400	0	20	1.7
    2400	0.7	39.9	4.4
    2400	11.3	58.9	7.5
    2400	17.5	78	10.5
    2400	26.4	96.4	13.8
    2400	38.9	113.5	17.3
    2400	55.7	128.4	20.9
    2400	80	132	23.8
    2400	100	137	26.6
    2400	120	140	29
    2400	140	144	31.7
    2400	160	148	34.4
    2400	180	151	36.9
    2400	200	154	39.5
    2400	220	158	42.3
    2400	240	160	44.6
    2400	260	162	46.9
    2400	280	164	49.1
    2400	300	166	51.3
    2400	320	167	53.3
    2400	340	169	55.4
    2400	360	172	58
    2400	380	172	59.6
    2400	400	172	61
    2400	420	172	62.5
    2400	440	174	64.4
    2800	0	0	-1
    2800	0	20	1.6
    2800	0.7	39.9	4.3
    2800	11.3	58.9	7.3
    2800	20	73	9.8
    2800	40	80	12.1
    2800	60	86	14.5
    2800	80	92	17
    2800	100	97	19.5
    2800	120	102	22.1
    2800	140	106	24.5
    2800	160	110	26.9
    2800	180	114	29.4
    2800	200	118	31.9
    2800	220	121	34.2
    2800	240	124	36.5
    2800	260	127	38.8
    2800	280	129	40.9
    2800	300	131	42.9
    2800	320	133	44.8
    2800	340	135	46.8
    2800	360	138	49.7
    2800	380	139	51.3
    2800	400	140	52.9
    2800	420	141	54.3
    2800	440	141	55.3
    3200	0	0	-1
    3200	0	20	1.7
    3200	20	42	5.3
    3200	40	52	7.7
    3200	60	61	10.2
    3200	80	68	12.6
    3200	100	74	14.9
    3200	120	79	17.2
    3200	140	84	19.6
    3200	160	88	21.9
    3200	180	92	24.2
    3200	200	96	26.6
    3200	220	99	28.7
    3200	240	102	30.8
    3200	260	105	32.9
    3200	280	108	35
    3200	300	110	36.9
    3200	320	112	38.9
    3200	340	114	40.8
    3200	360	115	42.2
    3200	380	116	43.6
    3200	400	116	44.6
    3200	420	116	45.6
    3200	440	116	46.5
    3600	20	0	-1
    3600	20	12	0.8
    3600	40	28	3.6
    3600	60	40	6.3
    3600	80	49	8.9
    3600	100	56	11.2
    3600	120	62	13.5
    3600	140	68	15.9
    3600	160	73	18.3
    3600	180	77	20.4
    3600	200	81	22.6
    3600	220	84	24.5
    3600	240	87	26.6
    3600	260	90	28.6
    3600	280	92	30.4
    3600	300	94	32.1
    3600	320	97	34.1
    3600	340	99	35.7
    3600	360	100	37
    3600	380	101	38.7
    3600	400	101	39.7
    3600	420	102	40.7
    3600	440	102	41.6
    4000	50	0	-1
    4000	50	12	1
    4000	70	27	4.2
    4000	90	37	6.7
    4000	110	45	9.1
    4000	130	52	11.6
    4000	150	57	13.7
    4000	170	62	15.9
    4000	190	67	18.2
    4000	210	71	20.3
    4000	230	74	22.2
    4000	250	77	24.1
    4000	270	79	25.8
    4000	290	81	27.4
    4000	310	84	29.3
    4000	330	85	30.7
    4000	350	87	32.2
    4000	370	88	33.7
    4000	390	90	35.2
    4400	80	0	-1
    4400	80	14	1.8
    4400	100	27	4.8
    4400	120	35	7.2
    4400	140	43	9.8
    4400	160	49	12.1
    4400	180	54	14.2
    4400	200	58	16.2
    4400	220	62	18.3
    4400	240	66	20.3
    4400	260	69	22.2
    4400	280	72	24.1
    4400	300	74	25.6
    4400	320	75	26.8
    4400	340	77	28.4
    4400	360	78	29.5
    4400	380	79	30.7
    4400	400	79	31.5
    4800	110	0	-1
    4800	110	18	3
    4800	130	29	6
    4800	150	37	8.5
    4800	170	43	10.7
    4800	190	48	12.9
    4800	210	53	15.1
    4800	230	56	16.8
    4800	250	60	18.9
    4800	270	63	20.6
    4800	290	65	22.2
    4800	310	67	23.9
    4800	330	69	25.1
    4800	350	70	26.3
    4800	370	71	27.3
    4800	390	71	28
    4800	410	71	28.7
    5200	130	0	-1
    5200	130	18	3.3
    5200	150	28	6.2
    5200	170	35	8.6
    5200	190	41	10.8
    5200	210	46	13
    5200	230	49	14.7
    5200	250	53	16.6
    5200	270	56	18.3
    5200	290	59	20.1
    5200	310	61	21.6
    5200	330	62	22.7
    5200	350	63	23.7
    5200	360	63	24.1
    5600	140	0	-1
    5600	140	13	2.1
    5600	160	24	5.3
    5600	180	31	7.7
    5600	200	37	10
    5600	220	42	12.1
    5600	240	46	14
    5600	260	49	15.6
    5600	280	52	17.4
    5600	300	54	18.8
    5600	320	56	20.1
    5600	340	57	21.2
    5600	360	58	22.2
    6000	150	0	-1
    6000	150	5	0.1
    6000	170	19	4.1
    6000	190	28	7.1
    6000	210	35	9.7
    6000	230	39	11.4
    6000	250	44	13.6
    6000	270	46	14.9
    6000	290	49	16.6
    6000	310	51	17.9
    6000	330	52	18.9
    6000	350	53	19.9
    6000	360	54	20.5
    6400	170	0	-1
    6400	170	11	1.8
    6400	190	21	5.1
    6400	210	28	7.6
    6400	230	34	9.9
    6400	250	38	11.8
    6400	270	41	13.4
    6400	290	44	15
    6400	310	46	16.3
    6400	330	48	17.7
    6400	350	49	18.7
    6400	360	49	18.9
    6800	180	0	-1
    6800	180	10	1.7
    6800	200	20	5
    6800	220	27	7.4
    6800	240	32	9.6
    6800	260	36	11.4
    6800	280	39	13
    6800	300	42	14.7
    6800	320	43	15.6
    6800	340	44	16.5
    6800	360	45	16.9
    7200	190	0	-1
    7200	190	10	1.8
    7200	210	20	5.1
    7200	230	27	7.6
    7200	250	31	9.3
    7200	270	35	11.2
    7200	290	38	12.9
    7200	310	40	14.1
    7200	330	41	15
    7200	350	42	16
    7600	200	0	-1
    7600	200	9	1.4
    7600	220	19	4.7
    7600	240	25	7
    7600	260	30	9
    7600	280	33	10.5
    7600	300	36	12.1
    7600	320	38	13.3
    7600	340	39	14.3
    8000	210	0	-1
    8000	210	10	1.7
    8000	230	19	4.8
    8000	250	25	7.1
    8000	270	29	8.9
    8000	290	32	10.3
    8000	310	34	11.5
    8000	330	36	12.8
    8000	340	36	13.1


    ];

cogging_torque_data=[
    0	1
    400	0.2
    800	0.2
    1200	0.2
    1600	0.2
    2000	0.2
    2400	0.2
    2800	0.2
    3200	0.2
    3600	0.2
    4000	0.2
    4400	0.2
    4800	0.1
    5200	0.1
    5600	1.4

    ];
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
power_set = 21;%kw
torque_set = 87;%N
torque_step = 2;
speed_step = 400;
speed_set = 8000;
torque_compensate = 1;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

data(:,4) = data(:,4) + torque_compensate;

datarows = size(data,1);

j=1;
data_1(j,:) = data(1,:);
speed_cnt = 1;
for i = 2:1:datarows
    if (data(i,1) == data((i-1),1)) && (i < datarows)
        j = j + 1;
        data_1(j,:) = data(i,:);
    else
        if i == datarows
            j = j + 1;
            data_1(j,:) = data(i,:);
        end
        data_1_rows = size(data_1,1);

        id = data_1(:,2);
        iq = data_1(:,3);
        torque = data_1(:,4);

        speed_table(speed_cnt) = data_1(1,1);

        torque_power_limit = power_set * 9550 / speed_table(speed_cnt);
        torque_limit = min(torque_power_limit,torque_set);
        torque_max_1 = torque(data_1_rows);
        torque_max = min(torque_max_1,torque_limit);
        torque_end_1 = ceil(torque_max);

        extra_char_table(speed_cnt) = torque_max;

        torque_step_mod = mod(torque_end_1,torque_step);
        if torque_step_mod == 0
            torque_end = torque_end_1;
        else
            torque_end = torque_end_1 + (torque_step - torque_step_mod);
        end

        torque_actual = (0:torque_step:torque_end);
        id_actual = interp1(torque,id,torque_actual,'linear','extrap');
        iq_actual = interp1(torque,iq,torque_actual,'linear','extrap');
        %         FitId = polyfit(torque,id,4);
        %         FitIq = polyfit(torque,iq,4);
        %         id_actual = polyval(FitId,torque_actual);
        %         iq_actual = polyval(FitIq,torque_actual);

        if torque_end < torque_set
            for k = ((torque_end/torque_step)+2):1:((torque_set/torque_step)+1)
                id_actual(k) = id_actual((torque_end/torque_step)+1);
                iq_actual(k) = iq_actual((torque_end/torque_step)+1);
            end
        end

        for k = 1:1:((torque_set/torque_step)+1)
            id_table(speed_cnt,k) = id_actual(k);
            iq_table(speed_cnt,k) = iq_actual(k);
        end

        clear data_1;
        clear data_1_rows;
        clear torque;
        clear id;
        clear iq;
        clear torque_actual;
        clear id_actual;
        clear iq_actual;

        if i < datarows
            j=1;
            data_1(j,:) = data(i,:);
            speed_cnt = speed_cnt + 1;
        end
    end
end

speed_step_mod = mod(speed_table(speed_cnt),speed_step);
if speed_step_mod ~= 0
    for i = 1:1:((torque_set/torque_step)+1)
        id_table_last(i) = ((id_table(speed_cnt,i) - id_table((speed_cnt-1),i)) * speed_step / speed_step_mod) + id_table((speed_cnt-1),i);
        iq_table_last(i) = ((iq_table(speed_cnt,i) - iq_table((speed_cnt-1),i)) * speed_step / speed_step_mod) + iq_table((speed_cnt-1),i);

        id_table(speed_cnt,i) = id_table_last(i);
        iq_table(speed_cnt,i) = iq_table_last(i);
    end
    speed_table(speed_cnt) = speed_table(speed_cnt-1) + speed_step;
end

%%%%%%%%%%%%%%%%%%%%%%%%%%Write file%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
id_table = id_table.*10;
id_table = ceil(id_table);
iq_table = iq_table.*10;
iq_table = floor(iq_table);



fid = fopen('F:\Work\DataProcess\电流表\Test.txt','a');

id_iq_columns = size(id_table,2);

fprintf(fid,'  //iq_table\r\n');
fprintf(fid,'  {\r\n');
speed = speed_step;
while speed < speed_table(1)
    fprintf(fid,'    //%d\r\n',speed);
    fprintf(fid,'    {');
    for jj = 1:1:id_iq_columns
        if jj == id_iq_columns
            fprintf(fid,'%5d ',iq_table(1,jj));
        else
            fprintf(fid,'%5d,',iq_table(1,jj));
        end
    end
    fprintf(fid,'},\r\n');
    speed = speed + speed_step;
end
for j = 1:1:speed_cnt
    speed = speed_table(j);

    fprintf(fid,'    //%d\r\n',speed);
    fprintf(fid,'    {');
    for jj = 1:1:id_iq_columns
        if jj == id_iq_columns
            fprintf(fid,'%5d ',iq_table(j,jj));
        else
            fprintf(fid,'%5d,',iq_table(j,jj));
        end
    end
    if j == speed_cnt
        fprintf(fid,'}\r\n');
    else
        fprintf(fid,'},\r\n');
    end
end
fprintf(fid,'  },\r\n');

fprintf(fid,'  //id_table\r\n');
fprintf(fid,'  {\r\n');
speed = speed_step;
while speed < speed_table(1)
    fprintf(fid,'    //%d\r\n',speed);
    fprintf(fid,'    {');
    for ii = 1:1:id_iq_columns
        if ii == id_iq_columns
            fprintf(fid,'%5d ',id_table(1,ii));
        else
            fprintf(fid,'%5d,',id_table(1,ii));
        end
    end
    fprintf(fid,'},\r\n');
    speed = speed + speed_step;
end
for i = 1:1:speed_cnt
    speed = speed_table(i);

    fprintf(fid,'    //%d\r\n',speed);
    fprintf(fid,'    {');
    for ii = 1:1:id_iq_columns
        if ii == id_iq_columns
            fprintf(fid,'%5d ',id_table(i,ii));
        else
            fprintf(fid,'%5d,',id_table(i,ii));
        end
    end
    if i == speed_cnt
        fprintf(fid,'}\r\n');
    else
        fprintf(fid,'},\r\n');
    end
end
fprintf(fid,'  }\r\n');

extra_char_table = extra_char_table .* 10;
extra_char_table = floor(extra_char_table);

extra_speed_table = 0 : speed_step : speed_table(speed_cnt);
extra_handle_flag = 0;
for i = 1:1:((speed_table(speed_cnt) / speed_step) + 1)
    if extra_speed_table(i) < speed_table(1)
        extra_table_output(i) = extra_char_table(1);
    else
        if extra_handle_flag == 0
            extra_handle_flag = 1;
            delta = i - 1;
        end
        extra_table_output(i) = extra_char_table(i - delta);
    end
end

fprintf(fid,'//speed_table\r\n');
fprintf(fid,' ');
fprintf(fid,'%5d,',extra_speed_table);
fprintf(fid,'\r\n');
fprintf(fid,'//max_torque_table\r\n');
fprintf(fid,' ');
fprintf(fid,'%5d,',extra_table_output);
fprintf(fid,'\r\n');

cogging_torque_speed = (0:speed_step:speed_set);
cogging_torque = interp1(cogging_torque_data(:,1),cogging_torque_data(:,2),cogging_torque_speed,'linear','extrap');
cogging_torque = cogging_torque .* 10;
cogging_torque = round(cogging_torque);

fprintf(fid,'//cogging_torque_speed\r\n');
fprintf(fid,' ');
fprintf(fid,'%5d,',cogging_torque_speed);
fprintf(fid,'\r\n');
fprintf(fid,'//cogging_torque\r\n');
fprintf(fid,' ');
fprintf(fid,'%5d,',cogging_torque);
fprintf(fid,'\r\n');

id_iq_rows = speed_table(speed_cnt) / speed_step;
fprintf(fid,'转速数组数:');
fprintf(fid,'%5d,',id_iq_rows);
fprintf(fid,'     ');
fprintf(fid,'转矩数组数:');
fprintf(fid,'%5d,',id_iq_columns);

fclose(fid);

extra_char_table = extra_char_table .* 0.1;
speed_test = (0:speed_step:speed_set);
max_torque_test = interp1(speed_table,extra_char_table,speed_test,'linear','extrap');

toc
