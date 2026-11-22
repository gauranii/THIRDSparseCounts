# -----------------------------------------------------------------------------
# File:    checks/legacy/real_data_vectors.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Tables 3 to 6.
# Purpose: The data vectors of the original real-data script
#          (RealData_final.R, 2018-02-12), kept as the record the unit tests
#          compare data/*.csv with. X1 of n1 and X2 of n2 are the events and
#          sample sizes of the two arms.
# Usage:   sourced by tests/testthat/helper-legacy.R.
# -----------------------------------------------------------------------------

LEGACY_DATA <- list(
  niel_weise = list(
    X1 = c(3,3,9,7,6,4,3,2,19,2,7,1,5,11,0,1,3,1),
    n1 = c(117,35,195,136,157,139,177,39,103,122,64,58,175,180,105,262,362,69),
    X2 = c(0,1,2,0,5,1,1,1,1,1,0,0,3,6,0,0,1,4),
    n2 = c(116,44,208,130,151,98,174,74,97,113,66,70,188,187,118,252,345,64)),
  hornbuckle = list(
    n1 = c(1162,150,608,4210,554,4978,45880),
    n2 = c(5427,6836,6179,2923,692,8634,66208),
    X1 = c(2,0,1,1,1,0,10),
    X2 = c(17,15,37,9,3,2,45)),
  pursnani = list(
    X1 = c(4,5,7,6,6,28,43,86,85),
    n1 = c(72,90,51,149,96,205,504,798,1149),
    X2 = c(6,6,9,17,22,35,43,82,95),
    n2 = c(72,91,50,151,105,203,514,807,1138)))
