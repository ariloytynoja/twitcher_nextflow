########

mkdir -p twitcher_asm_nf/data
cd twitcher_asm_nf/data/

bam1=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/analysis/NIST_HG002_DraftBenchmark_defrabbV0.020-20250117/dipcall_output/GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap1.bam
bam2=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/analysis/NIST_HG002_DraftBenchmark_defrabbV0.020-20250117/dipcall_output/GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap2.bam

samtools view -h -Obam -o GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap1.part.bam $bam1 chr21 chr22 
samtools index GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap1.part.bam
samtools view -h -Obam -o GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap2.part.bam $bam2 chr21 chr22 
samtools index GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap2.part.bam

samtools merge -Obam -o GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.haps.part.bam GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap1.part.bam GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.hap2.part.bam 
samtools index GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.haps.part.bam  

cd ../

bam=data/GRCh38_HG2-T2TQ100-V1.1_dipcall-z2k.haps.part.bam

nextflow run main.nf --bam $bam --prefix HG002.asm_bam.part

cd ../

########

mkdir -p twitcher_vcf_nf/data
cd twitcher_vcf_nf/data/

vcf=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/analysis/NIST_HG002_DraftBenchmark_defrabbV0.020-20250117/GRCh38_HG2-T2TQ100-V1.1_smvar.vcf.gz 

bcftools view -r chr21,chr22 -Oz -o GRCh38_HG2-T2TQ100-V1.1_smvar.part.vcf.gz $vcf
bcftools index -f GRCh38_HG2-T2TQ100-V1.1_smvar.part.vcf.gz

bam=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/HG002_NA24385_son/PacBio_HiFi-Revio_20231031/HG002_PacBio-HiFi-Revio_20231031_48x_GRCh38-GIABv3.bam
vcf=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/analysis/PacBio_HiFi-Revio_20231031/pacbio-wgs-wdl_germline_20231031/HG002.GRCh38.deepvariant.phased.vcf.gz

samtools view -h -Obam -o HG002_PacBio-HiFi-Revio_part.bam $bam chr21 chr22
samtools index HG002_PacBio-HiFi-Revio_part.bam

bcftools view -r chr21,chr22 -Oz -o HG002.GRCh38.deepvariant.phased.part.vcf.gz $vcf
bcftools index -f HG002.GRCh38.deepvariant.phased.part.vcf.gz

cd ../

vcf=data/GRCh38_HG2-T2TQ100-V1.1_smvar.part.vcf.gz

nextflow run main.nf  --vcf $vcf --prefix HG002.benchmark_vcf.part

vcf=data/HG002.GRCh38.deepvariant.phased.part.vcf.gz
bam=data/HG002_PacBio-HiFi-Revio_part.bam

nextflow run main.nf  --vcf $vcf --bam $bam --prefix HG002.hifi_vcf.part

cd ../

########

mkdir -p twitcher_hifi_nf/data
cd twitcher_hifi_nf/data/

bam=https://ftp-trace.ncbi.nlm.nih.gov/ReferenceSamples/giab/data/AshkenazimTrio/HG002_NA24385_son/PacBio_HiFi-Revio_20231031/HG002_PacBio-HiFi-Revio_20231031_48x_GRCh38-GIABv3.bam

samtools view -h  -Obam -o HG002_PacBio-HiFi-Revio_part.bam $bam chr21 chr22
samtools index data/HG002_PacBio-HiFi-Revio_part.bam

cd ../

bam=data/HG002_PacBio-HiFi-Revio_part.bam

nextflow run main.nf --bam $bam --prefix HG002.hifi_bam.part

cd ../

########

