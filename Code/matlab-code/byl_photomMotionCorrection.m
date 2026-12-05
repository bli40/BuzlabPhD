function photometry_corrected = byl_photomMotionCorrection(method, signal, varargin)
    %byl_photomMotionCorrection deals with putative motion
    %    estimates and removes estimated motion / hemodynamic artifacts by
    %    either regressing out a control signal or with a moving median window

    method = lower(string(method));
    photometry_corrected = signal;

    switch method
        case "regression"
            if numel(varargin) < 1
                error('For method "regression", you must provide a control timeseries.');
            end

            controlSignal = varargin{1};

            if ~isequal(size(controlSignal), size(signal))
                error('The control timeseries must be the same size as signal.');
            end

            

        case "median"
            if numel(varargin) < 1
                error('For method "median", you must provide a window size.');
            end

            windowSize = varargin{1};

            if ~isscalar(windowSize) || ~isnumeric(windowSize) || windowSize <= 0
                error('Window size must be a positive numeric scalar.');
            end

            % Example placeholder:
            % photometry_corrected = signal - movmedian(signal, windowSize);

        otherwise
            error('Unknown method "%s".', method);

end

