clear; clc;
format shortG

%% 电机参数设置
powerSet = 21;                      % kW
torqueSet = 87;                     % Nm
torqueStep = 2;                     % Nm，默认2不用动
speedStep = 400;                    % rpm
speedSet = 8000;                    % rpm
torqueCompensate = 1;               % Nm（默认补偿值）
useInitialTorqueCompensate = false; % 0：使用实测反电动势 / 拖拽数据计算，1：使用上面默认值

%% Excel参数设置
calibrationSheet = ["标定数据整理", "Map数据整理", "MAP数据整理"];

%% 定位脚本位置
scriptName = mfilename("fullpath"); % 不带文件后缀

if ~isempty(scriptName)
    [scriptPath, scriptName, ~] = fileparts(scriptName);
    fprintf('IdqTableMaker脚本文件路径：%s.m\n\n', fullfile(scriptPath, scriptName));
    cd(scriptPath)
else
    warning("找不到脚本，将使用当前工作目录");
    scriptPath = pwd;
end

%% 读取excel
ext = "*.xlsx";
files = dir(ext);
files = files(~[files.isdir] & ~startsWith({files.name}, '~$'));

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

%% 弹窗选择sheet
[idx, ok] = listdlg( ...
    'PromptString', '请选择要读取的 Sheet：', ...
    'SelectionMode', 'multiple', ...
    'InitialValue', [4, 8], ...
    'ListString', cellstr(sheets), ...
    'ListSize', [260, 200], ...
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
        opts = detectImportOptions(excelPath, 'Sheet', selectedSheet(i), ...
            'VariableNamingRule', 'preserve');
        opts.VariableNamesRange = '1:1';
        opts.VariableUnitsRange = '2:2';
        opts.DataRange = 'A3';
        T{i} = readtable(excelPath, opts);
    else
        T{i} = readtable(excelPath, 'Sheet', selectedSheet(i), ...
            'VariableNamingRule', 'preserve');
    end
    fprintf('%s Sheet：共 %d 行，%d 列。\n', selectedSheet(i), height(T{i}), width(T{i}));
end

%% 零位处理
fprintf("================处理零位================\n")
zeroIdx = find(selectedSheet == "零位");
if isempty(zeroIdx)
    fprintf("\n未在选择的Sheet里发现零位数据\n")
    fprintf("跳过零位拟合\n")
    fprintf("================零位结束================\n\n")
else
    zeroTbl = T{zeroIdx};
    if ~all(ismember(["转速", "零位"], zeroTbl.Properties.VariableNames))
        error('零位Sheet 中缺少转速或零位列，请检查表头。');
    else
        fprintf("\n已在零位Sheet里找到转速和零位表头\n")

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

        fprintf('\n=== 零位线性拟合结果 ===\n');
        fprintf('拟合公式：零位 = %.6f * 转速 + %.4f\n', k, b);
        fprintf('R^2 = %.6f, RMSE = %.4f\n', r2, rmse);

        figure("Name", "零位拟合曲线", 'Color', 'w')
        scatter(speed, zeroPos, 40, 'filled', 'DisplayName', "实测数据")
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
    fprintf("================零位结束================\n\n")
end

%% 反电动势和摩擦扭矩
frictionTrqIdx = find(selectedSheet == "反电动势");
if isempty(frictionTrqIdx)
    fprintf("\n未在选择的Sheet里发现反电动势数据\n")
else
    frictionTrqTbl = T{frictionTrqIdx};
    frictionTrq = double(abs(frictionTrqTbl.TORQUE));
    frictionSpeed = double(frictionTrqTbl.SPEED);
    frictionSpeed(abs(frictionSpeed) < 50) = 0;

    rawFrictionSize = numel(frictionTrq);

    valid = ~isnan(frictionSpeed) & ~isnan(frictionTrq);
    frictionTrq = frictionTrq(valid);
    frictionSpeed = frictionSpeed(valid);

    validFrictionSize = numel(frictionTrq);

    friction_Speed_Torque = [frictionSpeed, frictionTrq];

    fprintf("================反电动势和摩擦扭矩================\n")
    % disp(friction_Speed_Torque);
    fprintf('%8s  %4s\n', '转速', '扭矩');
    fprintf('%8.0f  %8.4f\n', friction_Speed_Torque.');

    if ~useInitialTorqueCompensate
        torqueCompensate = (max(frictionTrq) + min(frictionTrq)) / 2;
        fprintf("取平均后torqueCompensate:%f\n", torqueCompensate)
        torqueCompensate = round(torqueCompensate, 0);
        fprintf("取整后torqueCompensate:%.1f\n", torqueCompensate)
    else
        fprintf("使用默认torqueCompensate:%.1f\n", torqueCompensate); %#ok<*UNRCH>
    end

    fprintf("================================\n\n")
end

%% 整理后的标定数据读取
calibrationDataIdx = find(ismember(selectedSheet, calibrationSheet), 1);
if isempty(calibrationDataIdx)
    fprintf("未在选择的Sheet里发现整理后标定数据\n")
    return
else
    calbrationDataTbl = T{calibrationDataIdx};
    calibrationSpeed = double(round(calbrationDataTbl.("电机转速") / 100, 0) * 100);
    calibrationId = double(abs(calbrationDataTbl.Id) / 10);
    calibrationIq = double(abs(calbrationDataTbl.Iq) / 10);
    calibrationAVLTorque = double(calbrationDataTbl.("AVL扭矩") / 10);

    validCal = ~isnan(calibrationSpeed) & ~isnan(calibrationId) & ~isnan(calibrationIq) & ~isnan(calibrationAVLTorque);
    if ~all(validCal)
        fprintf("标定数据整理Sheet里存在空行和缺失值,");
        fprintf("具体数据行数：%s\n程序结束\n", num2str(find(~validCal).'));
        return;
    end

    % calibrationSpeedStep = colon(400, speedStep, speedSet);
    % [isFound, firstSpeedStepIdx] = ismember(calibrationSpeedStep, calibrationSpeed);
    % calibrationAVLTorque(firstSpeedStepIdx(isFound)) = -torqueCompensate;

    % processedCalibrationData = [calibrationId, calibrationIq, calibrationAVLTorque];
end

%% 数据处理

% 提前做扭矩重复检查
hasDup = false;
speedTable = unique(calibrationSpeed, 'sorted'); % 列出所有转速点
numSpeedTable = numel(speedTable);

for k = 1:numSpeedTable
    curSpeed = speedTable(k);
    rowCurSpeedIdx = find(calibrationSpeed == curSpeed);
    rawCurSpeedOfTorque = calibrationAVLTorque(rowCurSpeedIdx);

    [uniqueRawTorque, ~, ic] = unique(rawCurSpeedOfTorque,'sorted');
    counts = accumarray(ic,1); % 计算索引出现的次数，结果按照索引升序排列
    dupGroups = find(counts>1);

    if ~isempty(dupGroups)
        hasDup = true;
        fprintf('转速 %d rpm 存在重复扭矩：\n', curSpeed);

        for d = 1:numel(dupGroups)
            dupVal = uniqueRawTorque(dupGroups(d));% 重复的扭矩值
            dupRows = rowCurSpeedIdx(ic==dupGroups(d));
            fprintf('扭矩 %.4f Nm 重复，Excel 行号：%s\n', dupVal, num2str((dupRows + 1).'));
        end
    end
end

if hasDup
    error('检测到原始AVL扭矩存在重复值，请先根据上方提示的Excel行号处理后再运行!');
    return
end

% 每组转速的第一个扭矩置为摩擦扭矩
calibrationSpeedStep = colon(400, speedStep, speedSet);
[isFound, firstSpeedStepIdx] = ismember(calibrationSpeedStep, calibrationSpeed);
calibrationAVLTorque(firstSpeedStepIdx(isFound)) = -torqueCompensate;

% 摩擦扭矩补偿
compensatedTorque = calibrationAVLTorque + torqueCompensate;

if 1 % TODO：暂时选取这种方式
    torqueGridMax = floor(torqueSet / torqueStep) * torqueStep; % 出现截断 floor(87/2)*2=86
else
    torqueGridMax = ceil(torqueSet / torqueStep) * torqueStep;  % ceil(87/2)*2 = 88
end
fprintf("torqueGridMax:%.2f\n", torqueGridMax);

torqueGrid = 0:torqueStep:torqueGridMax;
numTorqueCols = numel(torqueGrid);

idTable = zeros(numSpeedTable, numTorqueCols);
iqTable = zeros(numSpeedTable, numTorqueCols);
extraCharTable = zeros(1, numSpeedTable);

for speedCnt = 1:numSpeedTable
    curSpeed = speedTable(speedCnt);
    groupMask = (calibrationSpeed == curSpeed);

    id = calibrationId(groupMask);
    iq = calibrationIq(groupMask);
    torque = compensatedTorque(groupMask);
    [torqueUnique, firstIdx, tIdx] = unique(torque, 'sorted');

end
