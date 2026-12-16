/*
 * Run twb cli to post-process twitcher output.
 */

process TWB_PROCESS {
    tag "${sample}"
    label 'twb'

    publishDir "${params.outdir}/twb/${sample}", mode: 'copy'

    input:
    tuple val(sample), path(csv)
    path ref_fa
    path ref_fai
    path ref_gzi
    path gff
    path gff_tbi
    path masking
    path masking_tbi

    output:
    tuple val(sample), path("*.processed.csv.gz"),        emit: csv, optional: true
    tuple val(sample), path("*.postprocess_report.json"), emit: report, optional: true

    script:
    def chr  = csv.name.tokenize('.')[-3]
    def name = "${sample}.${chr}"
    """
    if [ \$(wc -l < ${csv}) -le 1 ]; then
        echo "Skipping ${csv}: no data rows found"
        touch ${name}.processed.csv.gz ${name}.postprocess_report.json
    else
        twb cli ${csv} \
            -o ${name}.processed.csv \
            -r \$(realpath ${ref_fa}) \
            -g \$(realpath ${gff}) \
            -m \$(realpath ${masking}) \
            -R ${name}.postprocess_report.json
        gzip ${name}.processed.csv
    fi
    """
}
