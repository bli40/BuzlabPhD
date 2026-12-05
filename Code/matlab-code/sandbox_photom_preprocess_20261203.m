%% Find Data Files
allFiles = dir("**/*.csv");
if numel(unique({allFiles.folder})) > 1
    warning('Multiple photometry folders detected.');
end
isParmFile = endsWith(string({allFiles.name}), "parms.csv", IgnoreCase=true);
dataFiles = allFiles(~isParmFile);
epochs = unique({dataFiles.folder});
numEpochs = numel(epochs);

% --- calc parms
fprintf('Calculating parms from files.')
parms = byl_calcParmsRBFMC();
fprintf(2,'\tDone!\n')

% --- check for parm file
parmFile = dir("**/*parms.csv");
file = [parmFile.folder filesep parmFile.name];
if ~isempty(parmFile)
    fprintf('Parms file detected. Reading. ');
    opts = detectImportOptions(file);
    opts.VariableNamesLine = 1;
    opts.DataLines = [2 Inf];
    opts.VariableNamingRule = "preserve";

    parms2 = readtable(file, opts);

    ROI = struct();
    for i = 1:numRegs
        roiName = sprintf("ROI%02d",i);
        ROI.(roiName) = parms2.(roiName);
    end
    a = [parms.sr_dg parms.sr_fp parms.numExcs parms.numROIs];
    b = [parms2.d_sr parms2.sr parms2.numEx parms2.numROI];
    if ~isequal(a, b)
        warning('Calculated parameters differ from those in the detected parms file.');
    else
        fprintf('Calculated parameters match with those in file.')
    end
    
    fprintf(2,'\tDone!\n')
else
    warning('No photometry.parms file detected. Unable to extract light intensities, ROI names, or task identity.')

end
fprintf("Found %i putative RBFMC data files.\n",numel(dataFiles));
fprintf('\t  <strong>Epochs:</strong> %i\n\t<strong>Channels:</strong> %i\n\t<strong> Digital:</strong> %i\n',numEpochs,parms.numExcs,parms.numDIOs);

%% Import Photometry Files
switch source 
    case 'rbfmc'
        fprintf('Building session cell structure...\n')
        sessioncell = cell(numEpochs, numel(dataFiles));

        for e = 1:numEpochs
            epoch_datafiles = dataFiles(cellfun(@(x) strcmp(x,epochs{e}), {dataFiles.folder}));
            for c = 1:numel(dataFiles)
                filestr = [epoch_datafiles(c).folder filesep epoch_datafiles(c).name];
                sessioncell{e,c} = readtable(filestr);
            end
            % --- make all lengths the same for just the light channels
            chanLength = cellfun(@(x) size(x,1),sessioncell(e,1:parms.numExcs));
            if max(abs(diff(chanLength))) > 0
                fprintf(2,'\tChannel sample numbers unequal. Removing %i extra samples.\n', max(abs(diff(chanLength))))
                minLength = min(chanLength(1,:));
                for c = 1:parms.numExcs
                    sessioncell{e,c} = sessioncell{e,c}(1:minLength,:);
                end
            end
        end

    case 'pyphotometry'
        % work-in-progress

    otherwise
        error("'%s' is not a recognized fiber photometry recording platform.",source);
end

%% Pre-Allocate Data Structure
session_szs = cellfun(@(x) size(x), sessioncell, 'UniformOutput',false);
photom_sz1 = 0;
digi_sz1 = 0;
[epoch_photom_len, epoch_digi_len] = deal(zeros(1,numEpochs+1));
for e = 1:numEpochs
    photom_sz1 = photom_sz1 + session_szs{e,1}(1);
    epoch_photom_len(e+1) = session_szs{e,1}(1);

    digi_sz1 = digi_sz1 + session_szs{e,end}(1);
    epoch_digi_len(e+1) = session_szs{e,end}(1);
end

epoch_photom_len = cumsum(epoch_photom_len);
epoch_digi_len = cumsum(epoch_digi_len);

photom_sz2 = session_szs{1,1}(2);
digi_sz2 = session_szs{1,end}(2);

vartypes = repmat("doublenan",1,5);
roi_var_names = ["dt","mc","dff","zs","ts"];
[green1,green2,green3,red1,red2,red3] = deal(table(Size=[photom_sz1 5],VariableTypes=vartypes,VariableNames=roi_var_names));
[iso1, iso2, iso3] = deal(table(Size=[photom_sz1 2],VariableTypes=["doublenan","doublenan"],VariableNames=["dt","ts"]));
digi = table(Size=[digi_sz1 digi_sz2],VariableTypes=["doublenan","doublenan"],VariableNames=["ch","ts"]);

%% Process Data
fs = parms.sr_fp; 
fc = 12;
[b, a] = butter(2,fc/(fs/2));
fprintf('De-noising - %d hz bandpass filtering...\n',fc);

E = sessioncell;
for e = 1:numEpochs
    for x = 1:parms.numExcs
        for r = 1:parms.numROIs
            roiName = sprintf("ROI%02d", r);
            E{e,x}.(roiName) = filtfilt(b, a, sessioncell{e,x}.(roiName)); % de-noising via LPF
            doubleExpFit = fit(E{e,x}.Time,E{e,x}.(roiName),'exp2');
            E{e,x}.(roiName) = E{e,x}.(roiName) - doubleExpFit(E{e,x}.Time); % photobleaching correction;
            
        end
    end
end
    

fprintf('Photo-bleaching correction - double exponential regression...\n')
g1fit1 = fit(E1.Time, g1dn, 'exp2');
r1fit1 = fit(E2.Time, r1dn, 'exp2');
i1fit1 = fit(EI.Time, i1dn, 'exp2');
g2fit1 = fit(E1.Time, g2dn, 'exp2');
r2fit1 = fit(E2.Time, r2dn, 'exp2');
i2fit1 = fit(EI.Time, i2dn, 'exp2');
g3fit1 = fit(E1.Time, g3dn, 'exp2');
r3fit1 = fit(E2.Time, r3dn, 'exp2');
i3fit1 = fit(EI.Time, i3dn, 'exp2');

g1dt = g1dn - g1fit1(E1.Time); 
r1dt = r1dn - r1fit1(E2.Time);
i1dt = i1dn - i1fit1(EI.Time);
g2dt = g2dn - g2fit1(E1.Time);
r2dt = r2dn - r2fit1(E2.Time);
i2dt = i2dn - i2fit1(EI.Time);
g3dt = g3dn - g3fit1(E1.Time);
r3dt = r3dn - r3fit1(E2.Time);
i3dt = i3dn - i3fit1(EI.Time);