clear; clc;
format shortG

%% 电机参数设置
powerSet = 21;                  % kW
torqueSet = 87;                 % Nm
torqueStep = 2;                 % Nm
speedStep = 400;                % rpm
speedSet = 8000;                % rpm
torqueCompensate = 1;           % Nm（默认补偿值）
useInitialTorqueCompensate = 0; % 0：使用实测反电动势/拖拽数据计算，1：使用上面默认值

% 扭矩表终点：
%   默认 ceil(torqueSet/torqueStep)*torqueStep -> torqueSet=87, step=2 时为 88 Nm (45 列: 0~88)
%   若要严格复刻旧脚本 1:1:(87/2+1) 被截断为 44 列 (0~86)，可改为 floor(torqueSet/torqueStep)*torqueStep
torqueGridMax = ceil(torqueSet / torqueStep) * torqueStep;

%% Excel与输出参数设置
calibrationSheet = ["标定数据整理", "Map数据整理", "MAP数据整理"];
outputFileName = "IdqTable_Output.txt";

%% 定位脚本位置
scriptName = mfilename("fullpath"); % 不带文件后缀

if ~isempty(scriptName)
    [scriptPath, scriptName, ~] = fileparts(scriptName);
    fprintf('脚本文件路径：%s.m\n\n', fullfile(scriptPath, scriptName));
    cd(scriptPath);
else
    warning("找不到脚本，将使用当前工作目录");
    scriptPath = pwd;
end

%% 读取 Excel 文件
ext = "*.xlsx";
files = dir(ext);
files = files(~[files.isdir] & ~startsWith({files.name}, '~$')); % 过滤 Excel 临时锁文件

if ~isempty(files)
    defFilePath = fullfile(files(1).folder, files(1).name);
else
    defFilePath = [scriptPath, filesep];
end

[excelName, excelDir] = uigetfile( ...
    {'*.xlsx;*.xls', 'Excel 文件 (*.xlsx, *.xls)'}, ...
    '请选择 Excel 文件', ...
    defFilePath);

if isequal(excelName, 0)
    disp('用户取消了文件选择，脚本结束。');
    return;
end

excelPath = fullfile(excelDir, excelName);
fprintf("选取的Excel文件：%s\n\n", excelPath);

sheets = sheetnames(excelPath);
if isempty(sheets)
    error('该 Excel 文件中没有找到任何工作表！');
end

%% 弹窗选择 Sheet（按名称自动预选标定表和反电动势表）
defaultIdx = find(ismember(sheets, [calibrationSheet, "反电动势"]));
if isempty(defaultIdx)
    defaultIdx = 1;
end

[idx, ok] = listdlg( ...
    'PromptString', '请选择要读取的 Sheet：', ...
    'SelectionMode', 'multiple', ...
    'InitialValue', defaultIdx, ...
    'ListString', cellstr(sheets), ...
    'ListSize', [260, 220], ...
    'Name', '选择工作表');

if ~ok
    disp('用户取消了 Sheet 选择，脚本结束。');
    return;
end

selectedSheet = sheets(idx);
fprintf('已选择 Sheet：%s\n', strjoin(selectedSheet, ', '));

%% 读取选中的 Sheet
numSelectedSheets = numel(selectedSheet);
T = cell(numSelectedSheets, 1);

for i = 1:numSelectedSheets
    if selectedSheet(i) == "反电动势"
        % 反电动势 Sheet：第 1 行为名称，第 2 行为单位，第 3 行开始为数据
        opts = detectImportOptions(excelPath, 'Sheet', selectedSheet(i), 'VariableNamingRule', 'preserve');
        opts.VariableNamesRange = '1:1';
        opts.VariableUnitsRange = '2:2';
        opts.DataRange = 'A3';
        T{i} = readtable(excelPath, opts);
    else
        T{i} = readtable(excelPath, 'Sheet', selectedSheet(i), 'VariableNamingRule', 'preserve');
    end
    fprintf('%s Sheet：共 %d 行，%d 列。\n', selectedSheet(i), height(T{i}), width(T{i}));
end

%% 零位处理
fprintf("\n================处理零位================\n");
zeroIdx = find(selectedSheet == "零位", 1);
if isempty(zeroIdx)
    fprintf("未在选择的Sheet里发现零位数据，跳过零位拟合。\n");
else
    zeroTbl = T{zeroIdx};
    if ~all(ismember(["转速", "零位"], zeroTbl.Properties.VariableNames))
        error('零位Sheet 中缺少"转速"或"零位"列，请检查表头。');
    end

    speed = double(zeroTbl.("转速"));
    zeroPos = double(zeroTbl.("零位"));

    valid = ~isnan(speed) & ~isnan(zeroPos);
    speed = speed(valid);
    zeroPos = zeroPos(valid);

    p = polyfit(speed, zeroPos, 1);
    k = p(1);
    b = p(2);
    zeroFit = polyval(p, speed);

    residual = zeroPos - zeroFit;
    ssRes = sum(residual.^2);
    ssTot = sum((zeroPos - mean(zeroPos)).^2);
    r2 = 1 - ssRes / ssTot;
    rmse = sqrt(mean(residual.^2));

    fprintf('=== 零位线性拟合结果 ===\n');
    fprintf('拟合公式：零位 = %.6f * 转速 + %.4f\n', k, b);
    fprintf('R^2 = %.6f, RMSE = %.4f\n', r2, rmse);

    figure("Name", "零位拟合曲线", 'Color', 'w');
    scatter(speed, zeroPos, 40, 'filled', 'DisplayName', "实测数据");
    hold on;

    speedLine = linspace(min(speed), max(speed), 200);
    plot(speedLine, polyval(p, speedLine), 'r-', 'LineWidth', 1.8, ...
        'DisplayName', sprintf('线性拟合: y = %.6f x + %.4f', k, b));
    hold off;

    grid on;
    xlabel('转速 (rpm)');
    ylabel('零位');
    title(sprintf('转速-零位线性拟合  (R^2 = %.5f, RMSE = %.3f)', r2, rmse));
    legend('Location', 'best');
end
fprintf("================零位结束================\n\n");

%% 反电动势和摩擦扭矩
hasFrictionData = false;
frictionTrqIdx = find(selectedSheet == "反电动势", 1);
if isempty(frictionTrqIdx)
    fprintf("未在选择的Sheet里发现反电动势数据，将使用默认 torqueCompensate = %.1f。\n\n", torqueCompensate);
else
    frictionTrqTbl = T{frictionTrqIdx};
    frictionTrq = double(abs(frictionTrqTbl.TORQUE));
    frictionSpeed = double(frictionTrqTbl.SPEED);
    frictionSpeed(abs(frictionSpeed) < 50) = 0;

    valid = ~isnan(frictionSpeed) & ~isnan(frictionTrq);
    frictionTrq = frictionTrq(valid);
    frictionSpeed = frictionSpeed(valid);

    % 按转速排序（若有重复转速，取平均值供后续 interp1 使用）
    [frictionSpeedUnique, ~, gIdx] = unique(frictionSpeed, 'sorted');
    frictionTrqUnique = accumarray(gIdx, frictionTrq, [], @mean);
    friction_Speed_Torque = [frictionSpeedUnique, frictionTrqUnique];
    hasFrictionData = ~isempty(friction_Speed_Torque);

    fprintf("================反电动势和摩擦扭矩================\n");
    fprintf('%8s  %8s\n', '转速', '扭矩');
    fprintf('%8.0f  %8.4f\n', friction_Speed_Torque.');

    if ~useInitialTorqueCompensate && hasFrictionData
        torqueCompensate = (max(frictionTrqUnique) + min(frictionTrqUnique)) / 2;
        fprintf("取平均后 torqueCompensate: %.4f\n", torqueCompensate);
        torqueCompensate = round(torqueCompensate, 0);
        fprintf("取整后 torqueCompensate: %.1f\n", torqueCompensate);
    else
        fprintf("使用默认 torqueCompensate: %.1f\n", torqueCompensate);
    end
    fprintf("==================================================\n\n");
end

%% 整理后标定数据读取
calibrationDataIdx = find(ismember(selectedSheet, calibrationSheet), 1);
if isempty(calibrationDataIdx)
    fprintf("未在选择的Sheet里发现整理后标定数据，脚本结束。\n");
    return;
end

calibrationDataTbl = T{calibrationDataIdx};
reqCols = ["电机转速", "Id", "Iq", "AVL扭矩"];
if ~all(ismember(reqCols, calibrationDataTbl.Properties.VariableNames))
    error('标定数据 Sheet 中缺少必要列：%s', strjoin(reqCols(~ismember(reqCols, calibrationDataTbl.Properties.VariableNames)), ', '));
end

calibrationSpeed = round(double(calibrationDataTbl.("电机转速")) / 100, 0) * 100;
calibrationId = abs(double(calibrationDataTbl.Id)) / 10;
calibrationIq = abs(double(calibrationDataTbl.Iq)) / 10;
calibrationAVLTorque = double(calibrationDataTbl.("AVL扭矩")) / 10;

% 过滤 NaN 行
validCal = ~isnan(calibrationSpeed) & ~isnan(calibrationId) & ~isnan(calibrationIq) & ~isnan(calibrationAVLTorque);
calibrationSpeed = calibrationSpeed(validCal);
calibrationId = calibrationId(validCal);
calibrationIq = calibrationIq(validCal);
calibrationAVLTorque = calibrationAVLTorque(validCal);

% 各转速阶梯首点扭矩置为 -torqueCompensate（已修复未过滤 isFound 的问题）
calibrationSpeedStep = speedStep : speedStep : speedSet;
[isFound, firstSpeedStepIdx] = ismember(calibrationSpeedStep, calibrationSpeed);
calibrationAVLTorque(firstSpeedStepIdx(isFound)) = -torqueCompensate;

% 全量扭矩补偿（补偿后首点恰好为 0 Nm）
calibrationAVLTorque = calibrationAVLTorque + torqueCompensate;

%% Id/Iq 查表与外特性计算
fprintf("================Id/Iq 查表计算================\n");
speedTable = unique(calibrationSpeed, 'sorted');
speedTable = speedTable(:).'; % 行向量
numSpeeds = numel(speedTable);

torqueGrid = 0 : torqueStep : torqueGridMax;
numTorqueCols = numel(torqueGrid);

idTable = zeros(numSpeeds, numTorqueCols);
iqTable = zeros(numSpeeds, numTorqueCols);
extraCharTable = zeros(1, numSpeeds);

for speedCnt = 1:numSpeeds
    curSpeed = speedTable(speedCnt);
    groupMask = (calibrationSpeed == curSpeed);

    id = calibrationId(groupMask);
    iq = calibrationIq(groupMask);
    torque = calibrationAVLTorque(groupMask);

    % 组内按扭矩升序排序；若存在重复扭矩则取均值，避免 interp1 报错
    [torqueUnique, ~, tIdx] = unique(torque, 'sorted');
    if numel(torqueUnique) < numel(torque)
        warning('转速 %d rpm 下存在重复扭矩点，已对 Id/Iq 取均值去重。', curSpeed);
        id = accumarray(tIdx, id, [], @mean);
        iq = accumarray(tIdx, iq, [], @mean);
        torque = torqueUnique;
    else
        [torque, sortOrder] = sort(torque);
        id = id(sortOrder);
        iq = iq(sortOrder);
    end

    if numel(torque) < 2
        error('转速 %d rpm 下有效数据点不足 2 个，无法插值。', curSpeed);
    end

    % 外特性最大扭矩上限
    if curSpeed > 0
        torquePowerLimit = powerSet * 9550 / curSpeed;
    else
        torquePowerLimit = torqueSet;
    end
    torqueLimit = min(torquePowerLimit, torqueSet);
    torqueMax = min(max(torque), torqueLimit);
    extraCharTable(speedCnt) = torqueMax;

    % 将插值终点向上对齐到 torqueStep 的整数倍
    torqueEnd = ceil(torqueMax / torqueStep) * torqueStep;
    torqueEnd = min(torqueEnd, torqueGridMax);

    % 线性插值（超出范围线性外推）
    torqueActual = 0 : torqueStep : torqueEnd;
    idActual = interp1(torque, id, torqueActual, 'linear', 'extrap');
    iqActual = interp1(torque, iq, torqueActual, 'linear', 'extrap');

    % 先用末值填满整行（实现高扭矩区间平顶补齐），再写入有效插值段
    numActual = numel(torqueActual);
    idTable(speedCnt, :) = idActual(end);
    iqTable(speedCnt, :) = iqActual(end);
    idTable(speedCnt, 1:numActual) = idActual;
    iqTable(speedCnt, 1:numActual) = iqActual;
end

% 若末档转速不是 speedStep 的整数倍，用最后两档线性外推对齐
speedStepMod = mod(speedTable(end), speedStep);
if speedStepMod ~= 0 && numSpeeds >= 2
    deltaSpeed = speedTable(end) - speedTable(end - 1);
    idTable(end, :) = idTable(end - 1, :) + (idTable(end, :) - idTable(end - 1, :)) * speedStep / deltaSpeed;
    iqTable(end, :) = iqTable(end - 1, :) + (iqTable(end, :) - iqTable(end - 1, :)) * speedStep / deltaSpeed;
    fprintf('末档转速 %d rpm 已线性外推对齐到 %d rpm。\n', speedTable(end), speedTable(end - 1) + speedStep);
    speedTable(end) = speedTable(end - 1) + speedStep;
end

% 缩放 ×10 并按原规则取整
idTableOut = ceil(idTable .* 10);
iqTableOut = floor(iqTable .* 10);
extraCharTableOut = floor(extraCharTable .* 10);

%% 导出 C 数组格式文本
outputPath = fullfile(scriptPath, outputFileName);
fid = fopen(outputPath, 'w');
if fid == -1
    error('无法打开输出文件：%s', outputPath);
end

try
    % 1. 输出 iq_table（低速缺失档用第 1 档前置补齐）
    fprintf(fid, '  //iq_table\r\n');
    fprintf(fid, '  {\r\n');
    for spd = speedStep : speedStep : (speedTable(1) - speedStep)
        fprintf(fid, '    //%d\r\n', spd);
        fprintf(fid, '    {');
        fprintf(fid, '%5d,', iqTableOut(1, 1:end-1));
        fprintf(fid, '%5d },\r\n', iqTableOut(1, end));
    end
    for j = 1:numSpeeds
        fprintf(fid, '    //%d\r\n', speedTable(j));
        fprintf(fid, '    {');
        fprintf(fid, '%5d,', iqTableOut(j, 1:end-1));
        if j == numSpeeds
            fprintf(fid, '%5d }\r\n', iqTableOut(j, end));
        else
            fprintf(fid, '%5d },\r\n', iqTableOut(j, end));
        end
    end
    fprintf(fid, '  },\r\n');

    % 2. 输出 id_table（低速缺失档用第 1 档前置补齐）
    fprintf(fid, '  //id_table\r\n');
    fprintf(fid, '  {\r\n');
    for spd = speedStep : speedStep : (speedTable(1) - speedStep)
        fprintf(fid, '    //%d\r\n', spd);
        fprintf(fid, '    {');
        fprintf(fid, '%5d,', idTableOut(1, 1:end-1));
        fprintf(fid, '%5d },\r\n', idTableOut(1, end));
    end
    for j = 1:numSpeeds
        fprintf(fid, '    //%d\r\n', speedTable(j));
        fprintf(fid, '    {');
        fprintf(fid, '%5d,', idTableOut(j, 1:end-1));
        if j == numSpeeds
            fprintf(fid, '%5d }\r\n', idTableOut(j, end));
        else
            fprintf(fid, '%5d },\r\n', idTableOut(j, end));
        end
    end
    fprintf(fid, '  }\r\n');

    % 3. 输出外特性 speed_table 和 max_torque_table
    extraSpeedTable = 0 : speedStep : speedTable(end);
    extraTableOutput = zeros(size(extraSpeedTable));
    lowMask = extraSpeedTable < speedTable(1);
    extraTableOutput(lowMask) = extraCharTableOut(1);
    extraTableOutput(~lowMask) = interp1(speedTable, extraCharTableOut, extraSpeedTable(~lowMask), 'linear', 'extrap');

    fprintf(fid, '//speed_table\r\n');
    fprintf(fid, ' ');
    fprintf(fid, '%5d,', extraSpeedTable);
    fprintf(fid, '\r\n');
    fprintf(fid, '//max_torque_table\r\n');
    fprintf(fid, ' ');
    fprintf(fid, '%5d,', round(extraTableOutput));
    fprintf(fid, '\r\n');

    % 4. 输出齿槽/摩擦扭矩表
    if hasFrictionData
        coggingTorqueSpeed = 0 : speedStep : speedSet;
        coggingTorque = interp1(friction_Speed_Torque(:, 1), friction_Speed_Torque(:, 2), coggingTorqueSpeed, 'linear', 'extrap');
        coggingTorque = round(coggingTorque .* 10);

        fprintf(fid, '//cogging_torque_speed\r\n');
        fprintf(fid, ' ');
        fprintf(fid, '%5d,', coggingTorqueSpeed);
        fprintf(fid, '\r\n');
        fprintf(fid, '//cogging_torque\r\n');
        fprintf(fid, ' ');
        fprintf(fid, '%5d,', coggingTorque);
        fprintf(fid, '\r\n');
    else
        fprintf('未提供反电动势/摩擦扭矩数据，已跳过 cogging_torque 表输出。\n');
    end

    % 5. 输出数组维度摘要
    idIqRows = speedTable(end) / speedStep;
    fprintf(fid, '转速数组数:%5d,     转矩数组数:%5d,', idIqRows, numTorqueCols);
catch ME
    fclose(fid);
    rethrow(ME);
end
fclose(fid);

% 末尾验证变量（仅工作区查看）
maxTorqueTest = interp1(speedTable, extraCharTableOut .* 0.1, 0:speedStep:speedSet, 'linear', 'extrap');

fprintf('输出文件已生成：%s\n', outputPath);
fprintf('转速范围：%d ~ %d rpm（%d 档，步长 %d rpm）\n', speedStep, speedTable(end), idIqRows, speedStep);
fprintf('转矩范围：0 ~ %d Nm（%d 列，步长 %d Nm）\n', torqueGridMax, numTorqueCols, torqueStep);
fprintf("==============================================\n");
