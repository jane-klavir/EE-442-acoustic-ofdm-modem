function img = img_load(sz)
% IMG_LOAD  The cameraman test image as a sz x sz uint8 grayscale image.
% cameraman.tif (256 x 256) ships with MATLAB's Image Processing Toolbox.
% It is reduced by block averaging (no toolbox function needed), so sz must divide 256.
    try
        I = imread('cameraman.tif');
    catch
        error(['cameraman.tif not found (Image Processing Toolbox). ', ...
               'Put any grayscale image named cameraman.tif in the current folder.']);
    end
    if size(I, 3) > 1, I = mean(double(I), 3); end
    I = double(I(1:256, 1:256));
    f = 256 / sz;
    if mod(f, 1) ~= 0, error('sz must divide 256 (e.g. 64 or 128)'); end
    img = uint8(round(squeeze(mean(mean(reshape(I, f, sz, f, sz), 1), 3))));
end
