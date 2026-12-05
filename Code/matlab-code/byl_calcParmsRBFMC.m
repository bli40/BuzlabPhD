function parms = byl_calcParmsRBFMC()
% Calculate Doric RBFMC parameters from daily recording structure.
%   function reads the different Doric files and extracts:
%       - number of excitation channels
%       - number of ROIs
%       - number of digital inputs/outputs
%       - photometry sample rate
%       - digital system sample rate

    csvFiles = dir("**/*.csv");
    isParmFile = endsWith(string({csvFiles.name}), "parms.csv", IgnoreCase=true);
    dataFiles = csvFiles(~isParmFile);
    
    % --- read headers
    headers = cell(numel(dataFiles),1);
    for k = 1:numel(dataFiles)
        file = fullfile(dataFiles(k).folder, dataFiles(k).name);
        opts = detectImportOptions(file);
        headers{k} = opts.VariableNames;
    end
    
    % --- calculate parms from headers
    numROIs = max(cellfun(@(x) sum(x), cellfun(@(x) contains(x,'ROI'),headers,'UniformOutput',false)));
    numDIOs = max(cellfun(@(x) sum(x), cellfun(@(x) contains(x,'DigitalCh'),headers,'UniformOutput',false)));
    
    % *** currently the following code assumes that users only export the
    % the photometry channels and the digital system channels and that the
    % digital channels are the last indexed -csv files from Doric.
    if numDIOs > 0
        numExcs = numel(dataFiles) - 1;
    elseif numDIOs == 0
        numExcs = numel(dataFiles);
    end
    
    times = cell(numel(dataFiles),1);
    for k = 1:numel(dataFiles)
        file = fullfile(dataFiles(k).folder, dataFiles(k).name);
        data = readtable(file, 'VariableNamingRule', 'preserve');
        times{k} = data.Time;
    end
    sr_cell = round(cellfun(@(x) 1/mean(diff(x)), times));
    sr_fp = mode(sr_cell);
    sr_dg = max(sr_cell);
    
    parms = struct('numExcs', numExcs, 'numROIs', numROIs, ...
        'numDIOs', numDIOs, 'sr_fp', sr_fp, 'sr_dg', sr_dg);
end