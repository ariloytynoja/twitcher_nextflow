/*
 * Run twitcher over selected (main) chromosomes on a BAM file.
 */

process TWITCHER_VCF {
    tag "${sample}:${chr}"
    label 'twitcher'

    publishDir "${params.outdir}/twitcher/${sample}/${chr}", mode: 'copy', saveAs: { filename ->
        file("${task.workDir}/${filename}").size() > 0 ? filename : null
    }
    
    input:
    tuple val(sample), path(vcf), path(tbi), path(ref), path(ref_fai), path(ref_gzi),
        path(bam), path(bai), path(mask), path(mask_tbi), val(chr), path(db_directory)

    output:
    tuple val(sample), path("*.vcf.gz"),          emit: vcf, optional: true
    tuple val(sample), path("*.csv.gz"),          emit: csv, optional: true
    tuple val(sample), path("*.failed.txt"),      emit: failed, optional: true
    tuple val(sample), path("*.stats.txt"),       emit: stats, optional: true
    tuple val(sample), path("*.alignstats.txt.gz"),  emit: alignstats, optional: true
    tuple val(sample), path("*.unresolvable.txt"),emit: unresolvable, optional: true

    script:
    def mem = task.memory.toGiga() + "gb"
    def name   = "${sample}.${chr}"
    def mask_command = params.full_genome ? "" : "-T <(zgrep -w ${chr} ${mask})"
    """
    set -x
    mkdir -p ${db_directory}

    twitcher vcf \
        ${vcf} \
        --reference ${ref} \
        --phasing-bam ${bam} \
        -r ${chr} $mask_command \
        --db ${db_directory}/known.${chr}.db \
        --cluster-strategy edit-mass \
        --memory-limit ${mem} \
        --threads ${task.cpus} \
        -o ${name}.vcf.gz \
        --only-realigned \
        --csv ${name}.csv.gz \
        --output-failed-alignments ${name}.failed.txt \
        --stat-output ${name}.stats.txt \
        --output-alignment-stats ${name}.alignstats.txt \
        --output-unresolvable  ${name}.unresolvable.txt \
        --range-extension ${params.range_extension} \
        2>${name}.log || { echo "twitcher failed on ${chr}, see ${name}.log"; cat ${name}.log; exit 1; }
    gzip ${name}.alignstats.txt
    
    if [ \$(zcat ${name}.csv.gz | wc -l) -le 1 ]; then
        rm ${name}.csv.gz ${name}.failed.txt ${name}.stats.txt ${name}.alignstats.txt.gz ${name}.unresolvable.txt
    fi
    """
}

process TWITCHER_VCF_PHASED {
    tag "${sample}:${chr}"
    label 'twitcher'

    publishDir "${params.outdir}/twitcher/${sample}/${chr}", mode: 'copy', saveAs: { filename ->
        file("${task.workDir}/${filename}").size() > 0 ? filename : null
    }
    
    input:
    tuple val(sample), path(vcf), path(tbi), path(ref), path(ref_fai), path(ref_gzi),
        path(mask), path(mask_tbi), val(chr), path(db_directory)

    output:
    tuple val(sample), path("*.vcf.gz"),          emit: vcf, optional: true
    tuple val(sample), path("*.csv.gz"),          emit: csv, optional: true
    tuple val(sample), path("*.failed.txt"),      emit: failed, optional: true
    tuple val(sample), path("*.stats.txt"),       emit: stats, optional: true
    tuple val(sample), path("*.alignstats.txt.gz"),  emit: alignstats, optional: true
    tuple val(sample), path("*.unresolvable.txt"),emit: unresolvable, optional: true

    script:
    def mem = task.memory.toGiga() + "gb"
    def name   = "${sample}.${chr}"
    def mask_command = params.full_genome ? "" : "-T <(zgrep -w ${chr} ${mask})"
    """
    set -x
    mkdir -p ${db_directory}

    twitcher vcf \
        ${vcf} \
        --reference ${ref} \
        -r ${chr} $mask_command \
        --db ${db_directory}/known.${chr}.db \
        --cluster-strategy edit-mass \
        --memory-limit ${mem} \
        --threads ${task.cpus} \
        -o ${name}.vcf.gz \
        --only-realigned \
        --csv ${name}.csv.gz \
        --output-failed-alignments ${name}.failed.txt \
        --stat-output ${name}.stats.txt \
        --output-alignment-stats ${name}.alignstats.txt \
        --output-unresolvable  ${name}.unresolvable.txt \
        --range-extension ${params.range_extension} \
        2>${name}.log || { echo "twitcher failed on ${chr}, see ${name}.log"; cat ${name}.log; exit 1; }
    gzip ${name}.alignstats.txt
    
    if [ \$(zcat ${name}.csv.gz | wc -l) -le 1 ]; then
        rm ${name}.csv.gz ${name}.failed.txt ${name}.stats.txt ${name}.alignstats.txt.gz ${name}.unresolvable.txt
    fi
    """
}