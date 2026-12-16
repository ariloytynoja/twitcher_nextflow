/*
 * Filter per-chromosome processed CSVs with twb cli, then concatenate
 * all filtered files into a single combined CSV with csvtk.
 * Both twb and csvtk are expected in the twb container.
 */

process TWB_FILTER {
    tag "${sample}"
    label 'twb'

    publishDir "${params.outdir}/twb/filtered", mode: 'copy'

    input:
    tuple val(sample), path(csvs)
    path(twb_filter3)

    output:
    tuple val(sample), path("${sample}.*filter1.csv.gz"), emit: filter1, optional: true
    tuple val(sample), path("${sample}.*filter2.csv.gz"), emit: filter2, optional: true
    tuple val(sample), path("${sample}.*filter3.csv.gz"), emit: filter3, optional: true
    tuple val(sample), path("${sample}.*filter1.report.json"), emit: filter1_report, optional: true
    tuple val(sample), path("${sample}.*filter2.report.json"), emit: filter2_report, optional: true
    tuple val(sample), path("${sample}.*filter3.report.json"), emit: filter3_report, optional: true

    script:
    def concat_chroms = params.chrom ? 0 : 1
    """
    # Filter each per-chromosome CSV
    for csv in ${csvs}; do
        chr=\$(basename \${csv} | rev | cut -d. -f4 | rev)
        name=${sample}.\${chr}
        if [ \$(wc -l < \${csv}) -le 1 ]; then
            echo "Skipping \${csv}: no data rows found"
        else
            twb cli -O \$(realpath \${csv}) \
                -o \${name}.filter1.csv \
                -f ts_2_3_max:gte:8 \
                -f tsm_copy_identity:eq:1 \
                -f duplicate_group_is_representative:eq:1 \
                -f repeat_overlap:eq:0 \
                -f delta_total_edit_bp:gte:2 \
                --sample-label '""=foo' \
                -R \${name}.filter1.report.json
            gzip \${name}.filter1.csv

            twb cli -O \${name}.filter1.csv.gz \
                -o \${name}.filter2.csv \
                -f ts_2_3_max:gte:10 \
                -f tsm_copy_identity:eq:1 \
                -f duplicate_group_is_representative:eq:1 \
                -f repeat_overlap:eq:0 \
                -f delta_total_edit_bp:gte:2 \
                --sample-label '""=foo' \
                -R \${name}.filter2.report.json
            gzip \${name}.filter2.csv

            twb cli -O \${name}.filter2.csv.gz \
                -o \${name}.filter3.csv \
                --query-json ${twb_filter3} \
                --sample-label '""=foo' \
                -R \${name}.filter3.report.json
            gzip \${name}.filter3.csv
        fi
    done

    if [ $concat_chroms -eq 1 ]; then
        # Concatenate all filtered CSVs into one file
        filter1_files=\$(ls ${sample}.*.filter1.csv.gz | sort -V)
        filter2_files=\$(ls ${sample}.*.filter2.csv.gz | sort -V)
        filter3_files=\$(ls ${sample}.*.filter3.csv.gz | sort -V)

        csvtk concat \${filter1_files} | gzip -c > ${sample}.filter1.csv.gz
        csvtk concat \${filter2_files} | gzip -c >  ${sample}.filter2.csv.gz
        csvtk concat \${filter3_files} | gzip -c >  ${sample}.filter3.csv.gz

        rm \${filter1_files} \${filter2_files} \${filter3_files}

        filter1_files=\$(ls ${sample}.*.filter1.report.json | sort -V)
        filter2_files=\$(ls ${sample}.*.filter2.report.json | sort -V)
        filter3_files=\$(ls ${sample}.*.filter3.report.json | sort -V)

        cat \${filter1_files}  > ${sample}.filter1.report.json
        cat \${filter2_files}  > ${sample}.filter2.report.json
        cat \${filter3_files}  > ${sample}.filter3.report.json
    
        rm \${filter1_files} \${filter2_files} \${filter3_files}
    fi
    """
}
