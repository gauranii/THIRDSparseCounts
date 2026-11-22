# -----------------------------------------------------------------------------
# File:    checks/legacy/size_fcns.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: The functions of the original runs (2018-05-15), kept as the
#          record the unit tests compare R/ with. One change, so that the
#          file runs on R >= 4.3: the input checks
#          `|| is.na(X) == TRUE` are written `|| any(is.na(X))`.
# Usage:   sourced by tests/testthat/helper-legacy.R and checks/check_python.sh.
# -----------------------------------------------------------------------------

# ----------------------- Q Weighted Least Squares -----------------------------

QWLS <- function(X1 , X2, n.i1, n.i2){
  if (sum(X1 < 0) > 0 || any(is.na(X1))) {message("Incorrect values for X1")} 
  if (sum(X2 < 0) > 0 || any(is.na(X2))) {message("Incorrect values for X2")} 
  if (length(n.i1) != length(n.i2)) {message("Varying lengths for n1 and n2")} 
  if (sum(n.i1 < 2) > 0) {message("Incorrect values for n.i1")}
  if (sum(n.i2 < 2) > 0) {message("Incorrect values for n.i2")}
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  theta.hat.i1 <- pi.hat.i1 * (1 - pi.hat.i1)
  theta.hat.i2 <- pi.hat.i2 * (1 - pi.hat.i2)
  Y.i <- pi.hat.i1 - pi.hat.i2
  w.hat.i <- theta.hat.i1 /(n.i1 - 1) + theta.hat.i2 /(n.i2 - 1) 
  nonzero.w <- w.hat.i[which(w.hat.i != 0)]
  nonzero.y <- Y.i[which(w.hat.i != 0)]
  
  if (length(nonzero.w) != length(w.hat.i)) {
    tau.hat <- sum(nonzero.y/nonzero.w) / sum(1/nonzero.w)
    Q.i <- ((nonzero.y - tau.hat)^2) / nonzero.w
    v <- length(nonzero.w) - 1
    indicator <- 1
  } else {
    tau.hat <- sum(Y.i/w.hat.i) / sum(1/w.hat.i)
    Q.i <- ((Y.i - tau.hat)^2)/w.hat.i
    v <- length(w.hat.i) - 1
    indicator <- 0
  }
  
  Q <- sum(Q.i)
  
  if (v > 0) {
    output <- list(Q, v, pchisq(Q, v, lower.tail = FALSE), indicator)
    names(output) <- c("Q", "df", "pvalue", "indicator")  
  } else {
    output <- list(Q, v, NA, indicator)
    names(output) <- c("Q", "df", "pvalue", "indicator")  
  }
  return(output)
}

# -------------------------- Z Weighted Least Squares --------------------------

ZWLS <- function(QWLS){
  if (is.na(QWLS$Q) == TRUE) {message("Q test statistic is invalid")}
  if (QWLS$df < 0) {message("Incorrect value for degrees of freedom")}
  
  Z <- (QWLS$Q - (QWLS$df)) / sqrt(2 * (QWLS$df))
  
  if (is.na(c(Z)) == TRUE){
    return(NA)
  } else {
    if(Z < 0){
      Zsq <- 10e-16
    } else {
      Zsq <- Z * Z
    }
  }
  
  if (QWLS$df > 0) {
    output <- list(Zsq, pf(Zsq, 1, QWLS$df, lower.tail = FALSE),
                   pchisq(Zsq, 1, lower.tail = FALSE))
    names(output) <- c("ZWLS", "pvalue", "pvalueChi")  
  } else {
    output <- list(Zsq, NA, NA)
    names(output) <- c("ZWLS", "pvalue", "pvalueChi") 
  }
  return (output)
}

# -------------- Z Weighted Least Squares (Liu and Kelly) ----------------------

ZLWLS <- function(QWLS){
  if (is.na(QWLS$Q) == TRUE) {message("Q test statistic is invalid")}
  if (QWLS$df < 0) {message("Incorrect value for degrees of freedom")}
  
  Z <- (0.5 * log(QWLS$Q / (QWLS$df)) + 1/(2 * (QWLS$df))) / 
    sqrt(1 / (2 * (QWLS$df)))
  output <- list(Z, pnorm(Z, lower.tail = FALSE))
  names(output) <- c("ZLWLS", "pvalue")
  return (output)
}

# -------------------------- Z_V (Lipsitz) -------------------------------------

ZV <- function(X1, X2, n.i1, n.i2) {
  if (sum(X1 < 0) > 0 || any(is.na(X1))) {message("Incorrect values for X1")} 
  if (sum(X2 < 0) > 0 || any(is.na(X2))) {message("Incorrect values for X2")} 
  if (length(n.i1) != length(n.i2)) {message("Varying lengths for n1 and n2")} 
  if (sum(n.i1 < 2) > 0) {message("Incorrect values for n.i1")}
  if (sum(n.i2 < 2) > 0) {message("Incorrect values for n.i2")}
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  theta.hat.i1 <- pi.hat.i1 * (1 - pi.hat.i1)
  theta.hat.i2 <- pi.hat.i2 * (1 - pi.hat.i2)
  Y.i <- pi.hat.i1 - pi.hat.i2
  w.hat.i <- theta.hat.i1/(n.i1 - 1) + theta.hat.i2/(n.i2 - 1) 
  
  var1 <- (theta.hat.i1 * (1 + 3 * theta.hat.i1 * (n.i1 - 2))) / (n.i1^3)
  var2 <- (theta.hat.i2 * (1 + 3 * theta.hat.i2 * (n.i2 - 2))) / (n.i2^3)
  var3 <- (6 * theta.hat.i1 * theta.hat.i2) / (n.i1 * n.i2)
  var4 <- ((theta.hat.i1 / n.i1) + (theta.hat.i2 / n.i2))^2
  
  a.i <- var1 + var2 + var3 - var4
  b.i <- w.hat.i
  
  nonzero.w <- w.hat.i[which(w.hat.i != 0)]
  nonzero.y <- Y.i[which(w.hat.i != 0)]
  nonzero.a <- a.i[which(w.hat.i != 0)]
  nonzero.b <- b.i[which(w.hat.i != 0)]
  
  if (length(nonzero.w) != length(w.hat.i)) {
    D.i <- nonzero.y
    d.i <- nonzero.w
    tau.hat <- sum(D.i/nonzero.b) / sum(1/nonzero.b)
    Z.i <- ((D.i - tau.hat)^2 - d.i) / nonzero.a
    Zsq.i <- ((D.i - tau.hat)^2 - d.i)^2 / (nonzero.a * nonzero.a)
    Z <- sum(Z.i) / sqrt(sum(Zsq.i))
    v <- length(d.i) - 1
    indicator <- 1
  } else {
    D.i <- Y.i
    d.i <- w.hat.i
    tau.hat <- sum(D.i/b.i) / sum(1/b.i)
    Z.i <- ((D.i - tau.hat)^2 - d.i) / a.i
    Zsq.i <- ((D.i - tau.hat)^2 - d.i)^2 / (a.i * a.i)
    Z <- sum(Z.i) / sqrt(sum(Zsq.i))
    v <- length(d.i) - 1
    indicator <- 0
  }
  
  if (is.na(c(Z)) == TRUE){
    return(NA)
  } else {
    if(Z < 0){
      Zsq <- 10e-16
    } else {
      Zsq <- Z * Z
    }
  }
  
  if (v > 0) {
    output <- list(Zsq, pf(Zsq, 1, v, lower.tail = FALSE), indicator)
    names(output) <- c("Zsq", "pvalue", "indicator")  
  } else {
    output <- list(Zsq, NA, indicator)
    names(output) <- c("Zsq", "pvalue", "indicator")
  }
  return (output)
}

ZR <- function (X1, X2, n.i1, n.i2) {
  if (sum(X1 < 0) > 0 || any(is.na(X1))) {message("Incorrect values for X1")} 
  if (sum(X2 < 0) > 0 || any(is.na(X2))) {message("Incorrect values for X2")} 
  if (length(n.i1) != length(n.i2)) {message("Varying lengths for n1 and n2")} 
  if (sum(n.i1 < 2) > 0) {message("Incorrect values for n.i1")}
  if (sum(n.i2 < 2) > 0) {message("Incorrect values for n.i2")}
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  theta.hat.i1 <- pi.hat.i1 * (1 - pi.hat.i1)
  theta.hat.i2 <- pi.hat.i2 * (1 - pi.hat.i2)
  Y.i <- pi.hat.i1 - pi.hat.i2
  w.hat.i <- theta.hat.i1 /(n.i1 - 1) + theta.hat.i2 /(n.i2 - 1) 
  nonzero.w <- w.hat.i[which(w.hat.i != 0)]
  nonzero.y <- Y.i[which(w.hat.i != 0)]
  
  if (length(nonzero.w) != length(w.hat.i)) {
    tau.hat <- sum(nonzero.y/nonzero.w) / sum(1/nonzero.w)
    Q.i <- ((nonzero.y - tau.hat)^2) / nonzero.w
    R.i <- (Q.i - 1) * (Q.i - 1)
    v <- length(nonzero.w) - 1
    indicator <- 1
  } else {
    tau.hat <- sum(Y.i/w.hat.i) / sum(1/w.hat.i)
    Q.i <- ((Y.i - tau.hat)^2)/w.hat.i
    R.i <- (Q.i - 1) * (Q.i - 1)
    v <- length(w.hat.i) - 1
    indicator <- 0
  }
  
  Q <- sum(Q.i)
  R <- sum(R.i)
  Ts <- (Q - v) * (Q - v) / R
  
  if (v > 0) {
    output <- list(Ts, pf(Ts, 1, v, lower.tail = FALSE), indicator)
    names(output) <- c("ZWLSR", "pvalue", "indicator")  
  } else {
    output <- list(Ts, NA, indicator)
    names(output) <- c("ZWLSR", "pvalue", "indicator")
  }
  return(output)
}

ZK <- function (X1, X2, n.i1, n.i2) {
  if (sum(X1 < 0) > 0 || any(is.na(X1))) {message("Incorrect values for X1")} 
  if (sum(X2 < 0) > 0 || any(is.na(X2))) {message("Incorrect values for X2")} 
  if (length(n.i1) != length(n.i2)) {message("Varying lengths for n1 and n2")} 
  if (sum(n.i1 < 2) > 0) {message("Incorrect values for n.i1")}
  if (sum(n.i2 < 2) > 0) {message("Incorrect values for n.i2")}
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  theta.hat.i1 <- pi.hat.i1 * (1 - pi.hat.i1)
  theta.hat.i2 <- pi.hat.i2 * (1 - pi.hat.i2)
  Y.i <- pi.hat.i1 - pi.hat.i2
  w.hat.i <- theta.hat.i1 /(n.i1 - 1) + theta.hat.i2 /(n.i2 - 1) 
  a.i <- (1/n.i1 + 1/n.i2) * (1/n.i1 + 1/n.i2)
  b.i <- 1/n.i1 + 1/n.i2
  
  tau.hat <- sum(Y.i/b.i) / sum(1/b.i)
  Q.i <- ((Y.i - tau.hat)^2 - w.hat.i) / a.i
  R.i <- ((Y.i - tau.hat)^2 - w.hat.i)^2 / (a.i * a.i)
  v <- length(w.hat.i) - 1
  
  Z <- sum(Q.i) / sqrt(sum(R.i))
  Ts <- Z * Z
  
  if (v > 0) {
    output <- list(Ts, pf(Ts, 1, v, lower.tail = FALSE))
    names(output) <- c("ZK", "pvalue")  
  } else {
    output <- list(Ts, NA)
    names(output) <- c("ZK", "pvalue")
  }
  return(output)
}

# -------------------------------- Zhang ---------------------------------------

Zhang <- function(X1, X2, n1, n2) {
  L <- matrix(nrow = 2, ncol = length(n1))
  U <- matrix(nrow = 2, ncol = length(n1))
  delta <- numeric(length(X1))
  epsilon <- numeric(length(X1))
  
  pi.hat.i1 <- X1 / n1
  pi.hat.i2 <- X2 / n2
  
  zsq <- qnorm(0.975)^2
  C11 <- 1 +  zsq/n1
  C12 <- 2*pi.hat.i1 + zsq/n1
  C13 <- pi.hat.i1^2
  C21 <- 1 + zsq/n2
  C22 <- 2*pi.hat.i2 + zsq/n2
  C23 <- pi.hat.i2^2
  
  lower1 <- (C12 - sqrt((C12^2) - 4*C11*C13))/(2*C11)
  upper1 <- (C12 + sqrt((C12^2) - 4*C11*C13))/(2*C11)
  lower2 <- (C22 - sqrt((C22^2) - 4*C21*C23))/(2*C21)
  upper2 <- (C22 + sqrt((C22^2) - 4*C21*C23))/(2*C21)
  
  L[1,] <- pmax(lower1, rep(0, length(n1)))*as.numeric(X1 != 0)
  U[1,] <- pmin(upper1, pmax(rep(1, length(n1) )))
  L[2,] <- pmax(lower2, rep(0, length(n1)))*as.numeric(X2 != 0)
  U[2,] <- pmin(upper2, pmax(rep(1, length(n1) )))
  
  delta <- L[1,] * (1 - L[1,]) / n1 + U[2,] * (1 - U[2,]) / n2
  epsilon <- L[2,] * (1 - L[2,]) / n2 + U[1,] * (1 - U[1,]) / n1
  a <- pmax(delta, epsilon)
  
  Y.i <- pi.hat.i1 - pi.hat.i2
  nonzero.a <- a[which(a != 0)]
  nonzero.y <- Y.i[which(a != 0)]
  
  if (length(nonzero.a) != length(a)) {
    tau.hat <- sum(nonzero.y/nonzero.a) / sum(1/nonzero.a)
    Q.i <- ((nonzero.y - tau.hat)^2) / nonzero.a
    v <- length(nonzero.a) - 1
    indicator <- 1
  } else {
    tau.hat <- sum(Y.i/a) / sum(1/a)
    Q.i <- ((Y.i - tau.hat)^2)/a
    v <- length(a) - 1
    indicator <- 0
  }
  
  Qs <- sum(Q.i)
  
  if (v > 0) {
    output <- list(Qs, v, pchisq(Qs, v, lower.tail = FALSE), indicator)
    names(output) <- c("Qs", "df", "pvalue", "indicator")  
  } else {
    output <- list(Qs, v, NA, indicator)
    names(output) <- c("Qs", "df", "pvalue", "indicator")
  }
  return(output)
}


pi.mom <- function (pi.hat, n.i) {
  pi <- matrix(nrow = length(pi.hat), ncol = 4)
  
  for (i in seq_along(pi.hat)) {
    for (l in 1:4) {
      j <- seq(0, l - 1, 1)
      if ((n.i[i] < l) == FALSE) {
        pi[i, l] <- n.i[i]^l / prod(n.i[i] - j) * prod(pi.hat[i] - j/n.i[i]) 
      } else {
        pi[i, l] <- pi.hat[i]^l 
      }
    }  
  }
  return (pi)
}

theta.lc <- function(t, theta.hat, n, n.power, linear.comb = TRUE) {
  theta <- as.vector(t(theta.hat))/(n^n.power)
  
  if (linear.comb == TRUE) {
    lc <- sum(t * theta)
  } else if (linear.comb == FALSE){
    lc <- t[1] * theta[1] * theta[3]
  }
  return (lc)  
}


var.D <- function(X1, X2, n.i1, n.i2) {
  n.i <- n.i1 + n.i2
  n <- sum(n.i)
  d.i1 <- (1 - n.i/sum(n.i))*(n.i/(n.i1 - 1))
  d.i2 <- (1 - n.i/sum(n.i))*(n.i/(n.i2 - 1))
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  xi.hat.i <- pi.hat.i1 - pi.hat.i2
  xi.hat.bar <- sum(n.i * xi.hat.i) / n
  
  eta.1 <- pi.mom(pi.hat.i1, n.i1)
  eta.2 <- pi.mom(pi.hat.i2, n.i2)
  
  theta.hat <- array(NA, c(length(n.i1), 2, 2))
  theta.hat[ ,1,1] <- eta.1[,1] - eta.1[,2]
  theta.hat[ ,1,2] <- eta.1[,2] - 2*eta.1[,3] + eta.1[,4]
  theta.hat[ ,2,1] <- eta.2[,1] - eta.2[,2]
  theta.hat[ ,2,2] <- eta.2[,2] - 2*eta.2[,3] + eta.2[,4]
  
  var.xi.hat <- theta.hat[,1,1]/n.i1 + theta.hat[,2,1]/n.i2 
  T.xi <- sum(n.i * (xi.hat.i - xi.hat.bar)^2) - sum(n.i * (1 - n.i / n) * var.xi.hat)
  
  D <- matrix(nrow = length(n.i1), ncol = 3)
  N <- rbind(n.i1, n.i1, n.i2, n.i2)
  T <- matrix(nrow = 6, ncol = 4)
  U <- array(NA, c(length(n.i1), 4, 7))
  
  T[1,] <- c(4, 0, 0, 0)
  T[2,] <- c(0, 2, 0, 2)
  T[3,] <- c(1, -6, 1, -6)
  T[4,] <- c(1, -4, 1, -4)
  T[5,] <- c(-2, 10, -2, 10)
  T[6,] <- c(1, -6, 1, -6)
  
  for (k in 1:3) {
    for (j in 1:4) {
      U[ ,j, k] <- T[k, j] * (n.i^2) 
    }
  }
  
  for (k in 4:6) {
    for (j in 1:2) {
      U[ ,j ,k] <- T[k, j] * (d.i1^2)
    }
    for (j in 3:4) {
      U[ ,j ,k] <- T[k, j] * (d.i2^2)  
    }
  }
  
  for (j in 1:4) {
    U[ ,j, 7] <- T[6, j] * (-2 * n.i^2) *(1 - n.i/sum(n.i)) 
  }
  
  for (i in seq_along(n.i1)) {
    D[i, 1] <- theta.lc(U[i,,1], theta.hat[i,,], N[,i], n.power = 1, linear.comb = FALSE) + 
      theta.lc(U[i,,2], theta.hat[i,,], N[,i], n.power = 2, linear.comb = TRUE) + 
      theta.lc(U[i,,3], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
    D[i, 2] <- theta.lc(U[i,,4], theta.hat[i,,], N[,i], n.power = 1, linear.comb = TRUE) + 
      theta.lc(U[i,,5], theta.hat[i,,], N[,i], n.power = 2, linear.comb = TRUE) + 
      theta.lc(U[i,,6], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
    D[i, 3] <- theta.lc(U[i,,7], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
  }
  
  output <- list(T.xi, D)
  names(output) <- c("T.xi", "D")
  return (output)
}  

hybrid.eta <- function(pi.hat, n.i) {
  K <- length(n.i)
  eta.3 <- numeric(K)
  eta.4 <- numeric(K)
  
  for(i in 1:K) {
    n <- n.i[i]
    pi <- pi.hat[i]
    
    if (n == 2) {
      eta.3[i] <- pi^3
      eta.4[i] <- pi^4
    } 
    
    else if (n == 3) {
      eta.3[i] <- ((n^2/((n-1)*(n-2)))*pi*(pi - 1/n)*(pi - 2/n))
      eta.4[i] <- pi^4
    } 
    
    else if (n > 3) {
      eta.3[i] <- ((n^2/((n-1)*(n-2)))*pi*(pi - 1/n)*(pi - 2/n))  
      eta.4[i] <- ((n^3/((n-1)*(n-2)*(n-3)))*pi*(pi - 1/n)*(pi - 2/n)*(pi -3/n))
    }
  }
  
  output <- list(eta.3, eta.4)
  names(output) <- c("eta.3", "eta.4")
  return(output)
}

hybrid.varD <- function(X1, X2, n.i1, n.i2) {
  n.i <- n.i1 + n.i2
  n <- sum(n.i)
  d.i1 <- (1 - n.i/sum(n.i))*(n.i/(n.i1 - 1))
  d.i2 <- (1 - n.i/sum(n.i))*(n.i/(n.i2 - 1))
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  xi.hat.i <- pi.hat.i1 - pi.hat.i2
  xi.hat.bar <- sum(n.i * xi.hat.i) / n
  
  eta.11 <- pi.hat.i1
  eta.21 <- pi.hat.i2
  
  eta.12 <- ((n.i1 / (n.i1 - 1)) * pi.hat.i1 * (pi.hat.i1 - 1/n.i1))
  eta.22 <- ((n.i2 / (n.i2 - 1)) * pi.hat.i2 * (pi.hat.i2 - 1/n.i2))
  
  h1 <- hybrid.eta(pi.hat.i1, n.i1)
  h2 <- hybrid.eta(pi.hat.i2, n.i2)
  
  eta.13 <- h1$eta.3
  eta.14 <- h1$eta.4
  eta.23 <- h2$eta.3
  eta.24 <- h2$eta.4
  
  theta.hat <- array(NA, c(length(n.i1), 2, 2))
  theta.hat[ ,1,1] <- eta.11 - eta.12
  theta.hat[ ,1,2] <- eta.12 - 2*eta.13 + eta.14
  theta.hat[ ,2,1] <- eta.21 - eta.22
  theta.hat[ ,2,2] <- eta.22 - 2*eta.23 + eta.24
  
  var.xi.hat <- theta.hat[,1,1]/n.i1 + theta.hat[,2,1]/n.i2 
  T.xi <- sum(n.i * (xi.hat.i - xi.hat.bar)^2) - sum(n.i * (1 - n.i / n) * var.xi.hat)
  
  D <- matrix(nrow = length(n.i1), ncol = 3)
  N <- rbind(n.i1, n.i1, n.i2, n.i2)
  T <- matrix(nrow = 6, ncol = 4)
  U <- array(NA, c(length(n.i1), 4, 7))
  
  T[1,] <- c(4, 0, 0, 0)
  T[2,] <- c(0, 2, 0, 2)
  T[3,] <- c(1, -6, 1, -6)
  T[4,] <- c(1, -4, 1, -4)
  T[5,] <- c(-2, 10, -2, 10)
  T[6,] <- c(1, -6, 1, -6)
  
  for (k in 1:3) {
    for (j in 1:4) {
      U[ ,j, k] <- T[k, j] * (n.i^2) 
    }
  }
  
  for (k in 4:6) {
    for (j in 1:2) {
      U[ ,j ,k] <- T[k, j] * (d.i1^2)
    }
    for (j in 3:4) {
      U[ ,j ,k] <- T[k, j] * (d.i2^2)  
    }
  }
  
  for (j in 1:4) {
    U[ ,j, 7] <- T[6, j] * (-2 * n.i^2) *(1 - n.i/sum(n.i)) 
  }
  
  for (i in seq_along(n.i1)) {
    D[i, 1] <- theta.lc(U[i,,1], theta.hat[i,,], N[,i], n.power = 1, linear.comb = FALSE) + 
      theta.lc(U[i,,2], theta.hat[i,,], N[,i], n.power = 2, linear.comb = TRUE) + 
      theta.lc(U[i,,3], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
    D[i, 2] <- theta.lc(U[i,,4], theta.hat[i,,], N[,i], n.power = 1, linear.comb = TRUE) + 
      theta.lc(U[i,,5], theta.hat[i,,], N[,i], n.power = 2, linear.comb = TRUE) + 
      theta.lc(U[i,,6], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
    D[i, 3] <- theta.lc(U[i,,7], theta.hat[i,,], N[,i], n.power = 3, linear.comb = TRUE)
  }
  
  output <- list(T.xi, D)
  names(output) <- c("T.xi", "D")
  return (output)
}  


# ------------------------ New Test Statistic ----------------------------------

Tnew <- function(X1, X2, n.i1, n.i2) {
  if (length(n.i1) != length(n.i2)) {
    message("Varying lengths for n1 and n2")
  } 
  
  var <- var.D(X1, X2, n.i1, n.i2)
  T.xi <- var$T.xi
  D <- var$D
  
  var.T.xi <- sum(D[,1]) + sum(D[,2]) + sum(D[,3]) 
  Ts <- T.xi/sqrt(var.T.xi)
  
  output <- list(Ts, pnorm(Ts, lower.tail = FALSE))
  names(output) <- c("teststat", "pvalue")
  return(output)
} 

Tstat1 <- function(X1, X2, n.i1, n.i2) {
  if (length(n.i1) != length(n.i2)) {
    message("Varying lengths for n1 and n2")
  } 
  
  var <- hybrid.varD(X1, X2, n.i1, n.i2)
  T.xi <- var$T.xi
  D <- var$D
  
  var.T.xi <- sum(D[,1]) + sum(D[,2]) + sum(D[,3]) 
  Ts <- T.xi/sqrt(var.T.xi)
  
  output <- list(Ts, pnorm(Ts, lower.tail = FALSE))
  names(output) <- c("teststat", "pvalue")
  return(output)
} 

Tstat2 <- function(X1, X2, n.i1, n.i2) {
  if (length(n.i1) != length(n.i2)) {message("Varying lengths for n1 and n2")}
  
  pi.hat.i1 <- X1 / n.i1
  pi.hat.i2 <- X2 / n.i2
  n.i <- n.i1 + n.i2
  n <- sum(n.i)
  xi.hat.i <- pi.hat.i1 - pi.hat.i2
  xi.hat.bar <- sum(n.i * xi.hat.i) / n
  
  eta.11 <- pi.hat.i1
  eta.21 <- pi.hat.i2
  
  eta.12 <- ((n.i1 / (n.i1 - 1)) * pi.hat.i1 * (pi.hat.i1 - 1/n.i1))
  eta.22 <- ((n.i2 / (n.i2 - 1)) * pi.hat.i2 * (pi.hat.i2 - 1/n.i2))
  
  h1 <- hybrid.eta(pi.hat.i1, n.i1)
  h2 <- hybrid.eta(pi.hat.i2, n.i2)
  
  eta.13 <- h1$eta.3
  eta.14 <- h1$eta.4
  eta.23 <- h2$eta.3
  eta.24 <- h2$eta.4
  
  theta.11 <- eta.11 - eta.12
  theta.12 <- eta.12 - 2*eta.13 + eta.14
  theta.21 <- eta.21 - eta.22
  theta.22 <- eta.22 - 2*eta.23 + eta.24
  
  T.xi <- 0
  var1 <- theta.11/n.i1 + theta.21/n.i2 
  T.xi <- sum(n.i * (xi.hat.i - xi.hat.bar)^2) - sum(n.i * (1 - n.i / n) * var1)
  
  d.i1 <- (1 - n.i/sum(n.i))*(n.i/(n.i1 - 1))
  d.i2 <- (1 - n.i/sum(n.i))*(n.i/(n.i2 - 1))
  
  G <- 4*theta.11*theta.21/(n.i1*n.i2)
  F.i1 <- n.i^4/(n.i1^3 * n^2)
  F.i2 <- n.i^4/(n.i2^3 * n^2)
  E.i1 <- n.i^2/n.i1^2 - 3*(n.i^2)/(n.i1^3) - (n.i*(2*n.i1 - 3)*d.i1^2)/(n.i1^3) +
    (6*n.i*(n.i1 - 1)*d.i1)/(n.i1^3)
  E.i2 <- n.i^2/n.i2^2 - 3*(n.i^2)/(n.i2^3) - (n.i*(2*n.i2 - 3)*d.i2^2)/(n.i2^3) +
    (6*n.i*(n.i2 - 1)*d.i2)/(n.i2^3)
  
  VTxi <- sum(2*theta.12*E.i1) + sum(2*theta.22*E.i2) + 
    sum(theta.11*F.i1) + sum(theta.21*F.i2) + sum(G*n.i^2)
  
  Ts <- T.xi/sqrt(VTxi)
  
  output <- list(Ts, pnorm(Ts,lower.tail = FALSE))
  names(output) <- c("teststat", "pvalue")
  return(output)
}

p.values <- function(X1, X2, n1, n2) {
  p.values <- matrix(nrow = 3, ncol = 8)
  colnames(p.values) <- c("QWLS", "ZWLS", "ZLWLS", "ZWLSR", 
                          "ZV", "ZK", "Qs","T1")
  
  Qw <- QWLS(X1, X2, n1, n2)
  Zw <- ZWLS(Qw)
  Zl <- ZLWLS(Qw)
  Zv <- ZV(X1, X2, n1, n2)
  Zk <- ZK(X1, X2, n1, n2)
  Zr <- ZR(X1, X2, n1, n2)
  Zh <- Zhang(X1, X2, n1, n2)
  T1 <- Tnew(X1, X2, n1, n2)
  
  if (is.atomic(Zw) == TRUE) {
    p.values[1, ] <- round(c(Qw$Q, NA, Zl$ZLWLS, Zr$ZWLSR, 
                             Zv$Zsq, Zk$ZK, Zh$Qs, T1$teststat), 4)
    p.values[2, ] <- round(c(Qw$pvalue, NA, Zl$pvalue, Zr$pvalue,
                             Zv$pvalue, Zk$pvalue, Zh$pvalue, T1$pvalue), 4)
    p.values[3, ] <- as.numeric(p.values[2, ] <= 0.05)  
  } else if (is.atomic(Zv) == TRUE) {
    p.values[1, ] <- round(c(Qw$Q, Zw$ZWLS, Zl$ZLWLS, Zr$ZWLSR, 
                             NA, Zk$ZK, Zh$Qs, T1$teststat), 4)
    p.values[2, ] <- round(c(Qw$pvalue, Zw$pvalue, Zl$pvalue, Zr$pvalue,
                             NA, Zk$pvalue, Zh$pvalue, T1$pvalue), 4)
    p.values[3, ] <- as.numeric(p.values[2, ] <= 0.05)  
  } else {
    p.values[1, ] <- round(c(Qw$Q, Zw$ZWLS, Zl$ZLWLS, Zr$ZWLSR, 
                             Zv$Zsq, Zk$ZK, Zh$Qs, T1$teststat), 4)
    p.values[2, ] <- round(c(Qw$pvalue, Zw$pvalue, Zl$pvalue, Zr$pvalue,
                             Zv$pvalue, Zk$pvalue, Zh$pvalue, T1$pvalue), 4)
    p.values[3, ] <- as.numeric(p.values[2, ] <= 0.05)
  }
  return(p.values)
}

generate.n <- function (K, a, b) {
  output <- numeric(K)
  output[1] <- a
  for (i in 1:(K - 1)) {
    output[i + 1] <- output[i] + b*i 
  }
  return(output)
}

# ------------------------- Main Simulations -----------------------------------

Main.simulations <- function(B, K, C, Pi, N1, D){
  set.seed(8791)
  total.num.bad.runs <- 0
  total.num.runs <- 0
  total.num.empty <- 0
  
  graph.result <- matrix(0, nrow = length(C), ncol = 8)
  rownames(graph.result) <- C
  colnames(graph.result) <- c("QWLS", "ZWLSq", "ZLWLS", "ZWLSR", 
                              "ZV", "ZK", "Qs", "T1")
  
  for(i in 1:length(C)){
    if (Pi$indicator == 1) {
      prob1 <- rep(Pi$p, K)
    } else if (Pi$indicator == 2) {
      prob1 <- runif(K, Pi$a, Pi$b)
    }
    
    if (N1$indicator == 1) {
      n1 <- rep(N1$n, K)
    } else if (N1$indicator == 2) {
      n1 <- 20*2^((seq(1, K, 1) - 1) %% n)
    } else if (N1$indicator == 3) {
      n1 <- sample(N1$support, K, replace = TRUE)
    } else if (N1$indicator == 4) {
      n1 <- generate.n(K, N1$a, N1$b)
    }
    
    if (D$indicator == 1) {
      delta <- rep(D$d, K)
    } else if (D$indicator == 2) {
      delta <- seq(D$l, D$u, length=K)
    }
    
    prob2 <- prob1 + delta
    n2 <- C[i] * n1
    
    b <- 0
    while(b < B){
      X1 <- rbinom(n = K, size = n1, prob = prob1)
      X2 <- rbinom(n = K, size = n2, prob = prob2)
      
      result <- p.values(X1, X2, n1, n2)
      pv <- result[2,]
      
      if(is.na(sum(pv)) == FALSE){
        if(pv[1]<=.05){graph.result[i, 1] <- graph.result[i, 1] + 1}
        if(pv[2]<=.05){graph.result[i, 2] <- graph.result[i, 2] + 1}
        if(pv[3]<=.05){graph.result[i, 3] <- graph.result[i, 3] + 1}
        if(pv[4]<=.05){graph.result[i, 4] <- graph.result[i, 4] + 1}
        if(pv[5]<=.05){graph.result[i, 5] <- graph.result[i, 5] + 1}
        if(pv[6]<=.05){graph.result[i, 6] <- graph.result[i, 6] + 1}
        if(pv[7]<=.05){graph.result[i, 7] <- graph.result[i, 7] + 1}
        if(pv[8]<=.05){graph.result[i, 8] <- graph.result[i, 8] + 1}
        
        b <- b + 1
      } else if(is.na(sum(pv))){
        total.num.bad.runs <- total.num.bad.runs + 1
      }
      
      total.num.runs <- total.num.runs + 1
    }
  }
  graph.result <- round(graph.result/B, 5)
  print(graph.result)
}


size_cases <- function(N1) {
  B <- 10000
  C <- seq(1,10,1)
  D <- list(d = 0, indicator = 1)
  
  p <- 0.01
  a <- 0.001
  b1 <- 0.05
  b2 <- 0.20
  
  # -------------------------- Case 1: --------------------------------------- #
  
  K <- 10
  Pi <- list(p = p, indicator = 1)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 2: --------------------------------------- #
  
  K <- 15
  Pi <- list(p = p, indicator = 1)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 3: --------------------------------------- #
  
  K <- 20
  Pi <- list(p = p, indicator = 1)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 4: --------------------------------------- #
  
  K <- 10
  Pi <- list(a = a , b = b1, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 5: --------------------------------------- #
  
  K <- 15
  Pi <- list(a = a , b = b1, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 6: --------------------------------------- #
  
  K <- 20
  Pi <- list(a = a , b = b1, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 7: --------------------------------------- #
  
  K <- 10
  Pi <- list(a = a, b = b2, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 8: --------------------------------------- #
  
  K <- 15
  Pi <- list(a = a, b = b2, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------- Case 9: --------------------------------------- #
  
  K <- 20
  Pi <- list(a = a, b = b2, indicator = 2)
  
  print(xtable(Main.simulations(B=B, K=K, C=C, Pi=Pi, N1=N1, D=D),
               digits=c(0, 4, 4, 4, 4, 4, 4, 4, 4)))
  
  # -------------------------------------------------------------------------- # 
}
