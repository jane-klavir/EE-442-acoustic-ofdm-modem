function tag = ce_tag(conf)
% CE_TAG  Short name of a frame type, used in file names and tables.
    switch conf.ce.frame
        case 'single',   tag = 'single';
        case 'periodic', tag = sprintf('periodicK%d', conf.ce.K);
        case 'comb',     tag = sprintf('combP%d', conf.ce.P);
    end
end
