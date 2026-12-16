#!/usr/bin/env nextflow
nextflow.enable.dsl=2

// ---------------------------------------------------------------------------
// Modules
// ---------------------------------------------------------------------------
include { DOWNLOAD_REFERENCE      } from './modules/download_reference'
include { DOWNLOAD_STRATIFICATION } from './modules/download_stratification'
include { TWITCHER_VERSION        } from './modules/twitcher_version'
include { DOWNLOAD_DATABASE       } from './modules/download_database'
include { BCFTOOLS_INDEX          } from './modules/bcftools_index'
include { SAMTOOLS_INDEX          } from './modules/samtools_index'
include { TWITCHER_VCF            } from './modules/twitcher_vcf'
include { TWITCHER_VCF_PHASED     } from './modules/twitcher_vcf'
include { DOWNLOAD_ANNOTATION     } from './modules/download_annotation'
include { DOWNLOAD_REPEATMASK     } from './modules/download_repeatmask'
include { TWB_PROCESS             } from './modules/twb_process'
include { TWB_FILTER              } from './modules/twb_filter'
include { COPY_BAM                } from './modules/copy_bam'

// ---------------------------------------------------------------------------
// Workflow
// ---------------------------------------------------------------------------
workflow {

    // ---------------------------------------------------------------------------
    // Validate required inputs
    // ---------------------------------------------------------------------------
    if (!params.vcf) {
        error "ERROR: Please supply --vcf <path/to/calls.vcf.gz>"
    }

    // Download reference + index files
    DOWNLOAD_REFERENCE(
        params.ref_url,
        params.ref_fai,
        params.ref_gzi
    )

    // Download genome stratification mask
    DOWNLOAD_STRATIFICATION()

    // Get Twithcer version to get the right database
    TWITCHER_VERSION()

    // Download precomputed db-files for faster analysis
    if (params.download_db) {
        DOWNLOAD_DATABASE(TWITCHER_VERSION.out.version)
        db_download_done = DOWNLOAD_DATABASE.out.done
        db_directory = DOWNLOAD_DATABASE.out.db_dir
    } else {
        db_download_done = Channel.value(true)
        db_directory     = TWITCHER_VERSION.out.version
                           .map { version -> "${params.db_dir}/${version}" }
    }

    if (params.bam) {
        // Use pre-aligned BAM for phasing
        bam_ch = Channel.fromPath(params.bam, checkIfExists: true)

        def bai_path = params.bai ?
            file(params.bai) :
            file("${params.bam}.bai")

        if (bai_path.exists()) {
            bai_ch = Channel.fromPath(bai_path)
        } else {
            SAMTOOLS_INDEX(bam_ch)
            bai_ch = SAMTOOLS_INDEX.out.bai
        }
    } 
    
    // VCF file for analysis
    vcf_ch = Channel.fromPath(params.vcf)

    // Assuming vcf.gz suffix
    samplename_ch = vcf_ch.map { vcf ->
        params.prefix != "latest" ? params.prefix :
            vcf.name.replaceAll(/\.(vcf\.gz|vcf|bcf\.gz|bcf)$/, '')
    }
 
    def tbi_path = params.tbi ? 
        file(params.tbi) : 
        file("${params.vcf}.tbi")

    if (tbi_path.exists()) {
        tbi_ch = Channel.fromPath(tbi_path)
    } else {
        BCFTOOLS_INDEX(vcf_ch)
        tbi_ch = BCFTOOLS_INDEX.out.tbi
    }
 
    // Analyse only the chromosome defined or the set of full chromosomes
    chromosomes_ch = params.chrom ?
        Channel.of(params.chrom) :
        (params.chroms_file && new File(params.chroms_file).exists()) ?
        Channel.fromPath(params.chroms_file)
            .splitText()
            .map { it.trim() }
            .filter { it } :
        Channel.of(
            'chr1',  'chr2',  'chr3',  'chr4',  'chr5',  'chr6',
            'chr7',  'chr8',  'chr9',  'chr10', 'chr11', 'chr12',
            'chr13', 'chr14', 'chr15', 'chr16', 'chr17', 'chr18',
            'chr19', 'chr20', 'chr21', 'chr22', 'chrX'
        )

    if (params.bam) {

        // Build twitcher input channel from phasing
        twitcher_input_ch = samplename_ch
            .combine(vcf_ch)
            .combine(tbi_ch)
            .combine(DOWNLOAD_REFERENCE.out.ref_fa)
            .combine(DOWNLOAD_REFERENCE.out.ref_fai)
            .combine(DOWNLOAD_REFERENCE.out.ref_gzi)
            .combine(bam_ch)        // separate bam
            .combine(bai_ch)        // separate bai
            .combine(DOWNLOAD_STRATIFICATION.out.bed)
            .combine(DOWNLOAD_STRATIFICATION.out.bed_tbi)
            .combine(chromosomes_ch)
            .combine(db_directory)
            
        TWITCHER_VCF(twitcher_input_ch)
        csv_ch = TWITCHER_VCF.out.csv

    } else {

        // Build twitcher input channel from phased data
        twitcher_input_ch = samplename_ch
            .combine(vcf_ch)
            .combine(tbi_ch)
            .combine(DOWNLOAD_REFERENCE.out.ref_fa)
            .combine(DOWNLOAD_REFERENCE.out.ref_fai)
            .combine(DOWNLOAD_REFERENCE.out.ref_gzi)
            .combine(DOWNLOAD_STRATIFICATION.out.bed)
            .combine(DOWNLOAD_STRATIFICATION.out.bed_tbi)
            .combine(chromosomes_ch)
            .combine(db_directory)
            
        TWITCHER_VCF_PHASED(twitcher_input_ch)
        csv_ch = TWITCHER_VCF_PHASED.out.csv

    }

    // Download annotation files
    DOWNLOAD_ANNOTATION()
    DOWNLOAD_REPEATMASK()

    // Split per-chromosome CSVs into individual tuples
    twitcher_csv_ch = csv_ch
        .transpose()

    // Post-process twitcher output one CSV at a time
    TWB_PROCESS(
        twitcher_csv_ch,
        DOWNLOAD_REFERENCE.out.ref_fa,
        DOWNLOAD_REFERENCE.out.ref_fai,
        DOWNLOAD_REFERENCE.out.ref_gzi,
        DOWNLOAD_ANNOTATION.out.gff,
        DOWNLOAD_ANNOTATION.out.gff_tbi,
        DOWNLOAD_REPEATMASK.out.masking,
        DOWNLOAD_REPEATMASK.out.masking_tbi
    )

    twb_filter3_ch = Channel.fromPath(params.twb_filter3, checkIfExists: true)

    // Filter and concatenate processed CSVs
    TWB_FILTER(
        TWB_PROCESS.out.csv.groupTuple(),
        twb_filter3_ch
    )


    // Copy BAMs such that TWB will see them.
    if(params.bam && params.copy_bam) {
        bam_bai_ch = bam_ch.combine(bai_ch)

        COPY_BAM(
            samplename_ch
            .combine(bam_bai_ch)
            .map { sample, bam, bai -> tuple(sample, bam, bai) }
        )
    }
}