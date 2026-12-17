	.file	"distance.cpp"
	.text
	.p2align 4
	.globl	_Z16euclideanSquaredPKfS0_m
	.type	_Z16euclideanSquaredPKfS0_m, @function
_Z16euclideanSquaredPKfS0_m:
.LFB1857:
	.cfi_startproc
	endbr64
	pushq	%rbp
	.cfi_def_cfa_offset 16
	.cfi_offset 6, -16
	vpxor	%xmm0, %xmm0, %xmm0
	movq	%rsp, %rbp
	.cfi_def_cfa_register 6
	andq	$-64, %rsp
	subq	$192, %rsp
	movq	%fs:40, %rax
	movq	%rax, 184(%rsp)
	xorl	%eax, %eax
	vmovdqa64	%zmm0, (%rsp)
	vmovdqa64	%zmm0, 64(%rsp)
	testq	%rdx, %rdx
	je	.L2
	movq	%rdi, %rcx
	cmpq	$15, %rdx
	jbe	.L8
	movq	%rdx, %rdi
	vxorpd	%xmm3, %xmm3, %xmm3
	shrq	$4, %rdi
	vmovapd	%zmm3, %zmm4
	salq	$6, %rdi
	.p2align 4
	.p2align 3
.L4:
	vcvtps2pd	(%rsi,%rax), %zmm0
	vcvtps2pd	(%rcx,%rax), %zmm2
	vmovups	(%rcx,%rax), %zmm5
	vmovups	(%rsi,%rax), %zmm6
	addq	$64, %rax
	vextractf32x8	$0x1, %zmm6, %ymm1
	vcvtps2pd	%ymm1, %zmm1
	vsubpd	%zmm0, %zmm2, %zmm2
	vextractf32x8	$0x1, %zmm5, %ymm0
	vcvtps2pd	%ymm0, %zmm0
	vfmadd231pd	%zmm2, %zmm2, %zmm3
	vsubpd	%zmm1, %zmm0, %zmm0
	vfmadd231pd	%zmm0, %zmm0, %zmm4
	cmpq	%rdi, %rax
	jne	.L4
	movq	%rdx, %rax
	vmovapd	%zmm3, (%rsp)
	vmovapd	%zmm4, 64(%rsp)
	andq	$-16, %rax
	testb	$15, %dl
	je	.L2
.L3:
	leaq	1(%rax), %rdi
	vxorps	%xmm0, %xmm0, %xmm0
	vcvtss2sd	(%rcx,%rax,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rax,4), %xmm0, %xmm2
	vsubsd	%xmm2, %xmm1, %xmm1
	vfmadd213sd	(%rsp), %xmm1, %xmm1
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	2(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	3(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	4(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	5(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	6(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	7(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	8(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	9(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	10(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	11(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	leaq	12(%rax), %rdi
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm1, %xmm1
	vfmadd132sd	%xmm1, %xmm2, %xmm1
	leaq	13(%rax), %rdi
	vmovsd	%xmm1, (%rsp)
	cmpq	%rdx, %rdi
	jnb	.L2
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm3
	vsubsd	%xmm3, %xmm2, %xmm2
	vfmadd132sd	%xmm2, %xmm1, %xmm2
	addq	$14, %rax
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rax
	jnb	.L2
	vcvtss2sd	(%rcx,%rax,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rax,4), %xmm0, %xmm0
	vsubsd	%xmm0, %xmm1, %xmm0
	vfmadd132sd	%xmm0, %xmm2, %xmm0
	vmovsd	%xmm0, (%rsp)
	.p2align 4
	.p2align 3
.L2:
	movq	184(%rsp), %rax
	subq	%fs:40, %rax
	vxorpd	%xmm0, %xmm0, %xmm0
	vaddsd	(%rsp), %xmm0, %xmm0
	vaddsd	8(%rsp), %xmm0, %xmm0
	vaddsd	16(%rsp), %xmm0, %xmm0
	vaddsd	24(%rsp), %xmm0, %xmm0
	vaddsd	32(%rsp), %xmm0, %xmm0
	vaddsd	40(%rsp), %xmm0, %xmm0
	vaddsd	48(%rsp), %xmm0, %xmm0
	vaddsd	56(%rsp), %xmm0, %xmm0
	vaddsd	64(%rsp), %xmm0, %xmm0
	vaddsd	72(%rsp), %xmm0, %xmm0
	vaddsd	80(%rsp), %xmm0, %xmm0
	vaddsd	88(%rsp), %xmm0, %xmm0
	vaddsd	96(%rsp), %xmm0, %xmm0
	vaddsd	104(%rsp), %xmm0, %xmm0
	vaddsd	112(%rsp), %xmm0, %xmm0
	vaddsd	120(%rsp), %xmm0, %xmm0
	jne	.L19
	vzeroupper
	leave
	.cfi_remember_state
	.cfi_def_cfa 7, 8
	ret
.L8:
	.cfi_restore_state
	xorl	%eax, %eax
	jmp	.L3
.L19:
	vzeroupper
	call	__stack_chk_fail@PLT
	.cfi_endproc
.LFE1857:
	.size	_Z16euclideanSquaredPKfS0_m, .-_Z16euclideanSquaredPKfS0_m
	.p2align 4
	.globl	_Z14cosineDistancePKfS0_m
	.type	_Z14cosineDistancePKfS0_m, @function
_Z14cosineDistancePKfS0_m:
.LFB1858:
	.cfi_startproc
	endbr64
	leaq	8(%rsp), %r10
	.cfi_def_cfa 10, 0
	andq	$-64, %rsp
	vpxor	%xmm0, %xmm0, %xmm0
	pushq	-8(%r10)
	pushq	%rbp
	movq	%rsp, %rbp
	.cfi_escape 0x10,0x6,0x2,0x76,0
	pushq	%r10
	.cfi_escape 0xf,0x3,0x76,0x78,0x6
	subq	$680, %rsp
	movq	%fs:40, %rax
	movq	%rax, -56(%rbp)
	xorl	%eax, %eax
	vmovdqa64	%zmm0, -496(%rbp)
	vmovdqa64	%zmm0, -432(%rbp)
	vmovdqa64	%zmm0, -368(%rbp)
	vmovdqa64	%zmm0, -304(%rbp)
	vmovdqa64	%zmm0, -240(%rbp)
	vmovdqa64	%zmm0, -176(%rbp)
	testq	%rdx, %rdx
	je	.L21
	movq	%rdi, %rcx
	movq	%rdx, %r8
	cmpq	$15, %rdx
	jbe	.L37
	shrq	$4, %rdx
	vxorpd	%xmm8, %xmm8, %xmm8
	salq	$6, %rdx
	vmovapd	%zmm8, %zmm7
	vmovapd	%zmm8, %zmm6
	vmovapd	%zmm8, %zmm5
	vmovapd	%zmm8, %zmm4
	vmovapd	%zmm8, %zmm9
	.p2align 4
	.p2align 3
.L23:
	vmovups	(%rcx,%rax), %zmm2
	vmovups	(%rsi,%rax), %zmm0
	vcvtps2pd	(%rcx,%rax), %zmm3
	vextractf32x8	$0x1, %zmm2, %ymm1
	vcvtps2pd	(%rsi,%rax), %zmm2
	addq	$64, %rax
	vextractf32x8	$0x1, %zmm0, %ymm0
	vcvtps2pd	%ymm1, %zmm1
	vcvtps2pd	%ymm0, %zmm0
	vfmadd231pd	%zmm3, %zmm3, %zmm6
	vfmadd231pd	%zmm1, %zmm1, %zmm5
	vfmadd231pd	%zmm2, %zmm3, %zmm8
	vfmadd231pd	%zmm0, %zmm1, %zmm7
	vfmadd231pd	%zmm2, %zmm2, %zmm4
	vfmadd231pd	%zmm0, %zmm0, %zmm9
	cmpq	%rdx, %rax
	jne	.L23
	movq	%r8, %rax
	vmovapd	%zmm8, -240(%rbp)
	vmovapd	%zmm7, -176(%rbp)
	andq	$-16, %rax
	vmovapd	%zmm6, -368(%rbp)
	vmovapd	%zmm5, -304(%rbp)
	vmovapd	%zmm4, -496(%rbp)
	vmovapd	%zmm9, -432(%rbp)
	testb	$15, %r8b
	je	.L21
.L22:
	leaq	1(%rax), %rdx
	vxorps	%xmm1, %xmm1, %xmm1
	vcvtss2sd	(%rcx,%rax,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rax,4), %xmm1, %xmm2
	vmovsd	%xmm3, %xmm3, %xmm0
	vfmadd213sd	-368(%rbp), %xmm3, %xmm3
	vfmadd213sd	-240(%rbp), %xmm2, %xmm0
	vmovsd	%xmm3, -368(%rbp)
	vfmadd213sd	-496(%rbp), %xmm2, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	2(%rax), %rdx
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	3(%rax), %rdx
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	4(%rax), %rdx
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	5(%rax), %rdi
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdi,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	6(%rax), %rdi
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdi,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	7(%rax), %rdi
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdi,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	8(%rax), %rdx
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	9(%rax), %rdx
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	10(%rax), %rdx
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	11(%rax), %rdx
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	12(%rax), %rdx
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm3
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm0
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	13(%rax), %rdx
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm3, -368(%rbp)
	vmovsd	%xmm2, -496(%rbp)
	cmpq	%r8, %rdx
	jnb	.L21
	vcvtss2sd	(%rcx,%rdx,4), %xmm1, %xmm5
	vcvtss2sd	(%rsi,%rdx,4), %xmm1, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm0
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	addq	$14, %rax
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm5, -368(%rbp)
	vmovsd	%xmm4, -496(%rbp)
	cmpq	%r8, %rax
	jnb	.L21
	vcvtss2sd	(%rcx,%rax,4), %xmm1, %xmm2
	vcvtss2sd	(%rsi,%rax,4), %xmm1, %xmm1
	vfmadd231sd	%xmm2, %xmm1, %xmm0
	vfmadd132sd	%xmm2, %xmm5, %xmm2
	vfmadd132sd	%xmm1, %xmm4, %xmm1
	vmovsd	%xmm0, -240(%rbp)
	vmovsd	%xmm2, -368(%rbp)
	vmovsd	%xmm1, -496(%rbp)
	.p2align 4
	.p2align 3
.L21:
	vxorpd	%xmm2, %xmm2, %xmm2
	movl	$0, %ecx
	vaddsd	-368(%rbp), %xmm2, %xmm0
	vaddsd	-360(%rbp), %xmm0, %xmm0
	vaddsd	-352(%rbp), %xmm0, %xmm0
	vaddsd	-344(%rbp), %xmm0, %xmm0
	vaddsd	-336(%rbp), %xmm0, %xmm0
	vaddsd	-328(%rbp), %xmm0, %xmm0
	vaddsd	-320(%rbp), %xmm0, %xmm0
	vaddsd	-312(%rbp), %xmm0, %xmm0
	vaddsd	-304(%rbp), %xmm0, %xmm0
	vaddsd	-296(%rbp), %xmm0, %xmm0
	vaddsd	-288(%rbp), %xmm0, %xmm0
	vaddsd	-280(%rbp), %xmm0, %xmm0
	vaddsd	-272(%rbp), %xmm0, %xmm0
	vaddsd	-264(%rbp), %xmm0, %xmm0
	vaddsd	-256(%rbp), %xmm0, %xmm0
	vaddsd	-248(%rbp), %xmm0, %xmm0
	vucomisd	%xmm2, %xmm0
	setnp	%dl
	cmovne	%ecx, %edx
	vaddsd	-496(%rbp), %xmm2, %xmm1
	vaddsd	-488(%rbp), %xmm1, %xmm1
	vaddsd	-480(%rbp), %xmm1, %xmm1
	vaddsd	-472(%rbp), %xmm1, %xmm1
	vaddsd	-464(%rbp), %xmm1, %xmm1
	vaddsd	-456(%rbp), %xmm1, %xmm1
	vaddsd	-448(%rbp), %xmm1, %xmm1
	vaddsd	-440(%rbp), %xmm1, %xmm1
	vaddsd	-432(%rbp), %xmm1, %xmm1
	vaddsd	-424(%rbp), %xmm1, %xmm1
	vaddsd	-416(%rbp), %xmm1, %xmm1
	vaddsd	-408(%rbp), %xmm1, %xmm1
	vaddsd	-400(%rbp), %xmm1, %xmm1
	vaddsd	-392(%rbp), %xmm1, %xmm1
	vaddsd	-384(%rbp), %xmm1, %xmm1
	vaddsd	-376(%rbp), %xmm1, %xmm1
	vucomisd	%xmm2, %xmm1
	setnp	%al
	cmovne	%ecx, %eax
	testb	%dl, %dl
	je	.L44
	vmovsd	%xmm2, %xmm2, %xmm0
	testb	%al, %al
	jne	.L56
.L39:
	vmovsd	.LC3(%rip), %xmm0
.L56:
	vzeroupper
.L20:
	movq	-56(%rbp), %rax
	subq	%fs:40, %rax
	jne	.L57
	movq	-8(%rbp), %r10
	.cfi_remember_state
	.cfi_def_cfa 10, 0
	leave
	leaq	-8(%r10), %rsp
	.cfi_def_cfa 7, 8
	ret
	.p2align 4
	.p2align 3
.L44:
	.cfi_restore_state
	testb	%al, %al
	jne	.L39
	vmovsd	-240(%rbp), %xmm3
	vmovsd	-232(%rbp), %xmm18
	vmovsd	-224(%rbp), %xmm17
	vmovsd	-216(%rbp), %xmm16
	vmovsd	-208(%rbp), %xmm15
	vmovsd	-200(%rbp), %xmm14
	vmovsd	-192(%rbp), %xmm13
	vmovsd	-184(%rbp), %xmm12
	vmovsd	-176(%rbp), %xmm11
	vmovsd	-168(%rbp), %xmm10
	vmovsd	-160(%rbp), %xmm9
	vmovsd	-152(%rbp), %xmm8
	vmovsd	-144(%rbp), %xmm7
	vmovsd	-136(%rbp), %xmm6
	vmovsd	-128(%rbp), %xmm5
	vmovsd	-120(%rbp), %xmm4
	vucomisd	%xmm0, %xmm2
	ja	.L53
	vsqrtsd	%xmm0, %xmm0, %xmm2
	vzeroupper
.L31:
	vxorpd	%xmm0, %xmm0, %xmm0
	vucomisd	%xmm1, %xmm0
	ja	.L54
	vsqrtsd	%xmm1, %xmm1, %xmm1
.L34:
	vxorpd	%xmm0, %xmm0, %xmm0
	vmulsd	%xmm2, %xmm1, %xmm1
	vaddsd	%xmm0, %xmm3, %xmm0
	vaddsd	%xmm18, %xmm0, %xmm0
	vaddsd	%xmm17, %xmm0, %xmm0
	vaddsd	%xmm16, %xmm0, %xmm0
	vaddsd	%xmm15, %xmm0, %xmm0
	vaddsd	%xmm14, %xmm0, %xmm0
	vaddsd	%xmm13, %xmm0, %xmm0
	vaddsd	%xmm12, %xmm0, %xmm0
	vaddsd	%xmm11, %xmm0, %xmm0
	vaddsd	%xmm10, %xmm0, %xmm0
	vaddsd	%xmm9, %xmm0, %xmm0
	vaddsd	%xmm8, %xmm0, %xmm0
	vaddsd	%xmm7, %xmm0, %xmm0
	vaddsd	%xmm6, %xmm0, %xmm0
	vaddsd	%xmm5, %xmm0, %xmm0
	vaddsd	%xmm0, %xmm4, %xmm0
	vdivsd	%xmm1, %xmm0, %xmm1
	vmovsd	.LC4(%rip), %xmm0
	vcomisd	%xmm1, %xmm0
	ja	.L40
	vmovsd	.LC3(%rip), %xmm2
	vxorpd	%xmm0, %xmm0, %xmm0
	vcomisd	%xmm2, %xmm1
	ja	.L20
	vsubsd	%xmm1, %xmm2, %xmm0
	jmp	.L20
	.p2align 4
	.p2align 3
.L40:
	vmovsd	.LC2(%rip), %xmm0
	jmp	.L20
.L37:
	xorl	%eax, %eax
	jmp	.L22
.L57:
	call	__stack_chk_fail@PLT
.L53:
	vmovsd	%xmm5, -632(%rbp)
	vmovsd	%xmm6, -624(%rbp)
	vmovsd	%xmm7, -616(%rbp)
	vmovsd	%xmm8, -608(%rbp)
	vmovsd	%xmm9, -600(%rbp)
	vmovsd	%xmm10, -592(%rbp)
	vmovsd	%xmm11, -584(%rbp)
	vmovsd	%xmm12, -576(%rbp)
	vmovsd	%xmm13, -568(%rbp)
	vmovsd	%xmm14, -560(%rbp)
	vmovsd	%xmm15, -552(%rbp)
	vmovsd	%xmm16, -544(%rbp)
	vmovsd	%xmm17, -536(%rbp)
	vmovsd	%xmm18, -528(%rbp)
	vmovsd	%xmm3, -520(%rbp)
	vmovsd	%xmm4, -512(%rbp)
	vmovsd	%xmm1, -504(%rbp)
	vzeroupper
	call	sqrt@PLT
	vmovsd	-632(%rbp), %xmm5
	vmovsd	%xmm0, %xmm0, %xmm2
	vmovsd	-624(%rbp), %xmm6
	vmovsd	-616(%rbp), %xmm7
	vmovsd	-608(%rbp), %xmm8
	vmovsd	-600(%rbp), %xmm9
	vmovsd	-592(%rbp), %xmm10
	vmovsd	-584(%rbp), %xmm11
	vmovsd	-576(%rbp), %xmm12
	vmovsd	-568(%rbp), %xmm13
	vmovsd	-560(%rbp), %xmm14
	vmovsd	-552(%rbp), %xmm15
	vmovsd	-544(%rbp), %xmm16
	vmovsd	-536(%rbp), %xmm17
	vmovsd	-528(%rbp), %xmm18
	vmovsd	-520(%rbp), %xmm3
	vmovsd	-512(%rbp), %xmm4
	vmovsd	-504(%rbp), %xmm1
	jmp	.L31
.L54:
	vmovsd	%xmm5, -632(%rbp)
	vmovsd	%xmm6, -624(%rbp)
	vmovsd	%xmm7, -616(%rbp)
	vmovsd	%xmm8, -608(%rbp)
	vmovsd	%xmm9, -600(%rbp)
	vmovsd	%xmm10, -592(%rbp)
	vmovsd	%xmm11, -584(%rbp)
	vmovsd	%xmm12, -576(%rbp)
	vmovsd	%xmm13, -568(%rbp)
	vmovsd	%xmm14, -560(%rbp)
	vmovsd	%xmm15, -552(%rbp)
	vmovsd	%xmm16, -544(%rbp)
	vmovsd	%xmm17, -536(%rbp)
	vmovsd	%xmm18, -528(%rbp)
	vmovsd	%xmm3, -520(%rbp)
	vmovsd	%xmm4, -512(%rbp)
	vmovsd	%xmm2, -504(%rbp)
	vmovsd	%xmm1, %xmm1, %xmm0
	call	sqrt@PLT
	vmovsd	-632(%rbp), %xmm5
	vmovsd	%xmm0, %xmm0, %xmm1
	vmovsd	-624(%rbp), %xmm6
	vmovsd	-616(%rbp), %xmm7
	vmovsd	-608(%rbp), %xmm8
	vmovsd	-600(%rbp), %xmm9
	vmovsd	-592(%rbp), %xmm10
	vmovsd	-584(%rbp), %xmm11
	vmovsd	-576(%rbp), %xmm12
	vmovsd	-568(%rbp), %xmm13
	vmovsd	-560(%rbp), %xmm14
	vmovsd	-552(%rbp), %xmm15
	vmovsd	-544(%rbp), %xmm16
	vmovsd	-536(%rbp), %xmm17
	vmovsd	-528(%rbp), %xmm18
	vmovsd	-520(%rbp), %xmm3
	vmovsd	-512(%rbp), %xmm4
	vmovsd	-504(%rbp), %xmm2
	jmp	.L34
	.cfi_endproc
.LFE1858:
	.size	_Z14cosineDistancePKfS0_m, .-_Z14cosineDistancePKfS0_m
	.section	.rodata.cst8,"aM",@progbits,8
	.align 8
.LC2:
	.long	0
	.long	1073741824
	.align 8
.LC3:
	.long	0
	.long	1072693248
	.align 8
.LC4:
	.long	0
	.long	-1074790400
	.ident	"GCC: (Ubuntu 13.3.0-6ubuntu2~24.04.2) 13.3.0"
	.section	.note.GNU-stack,"",@progbits
	.section	.note.gnu.property,"a"
	.align 8
	.long	1f - 0f
	.long	4f - 1f
	.long	5
0:
	.string	"GNU"
1:
	.align 8
	.long	0xc0000002
	.long	3f - 2f
2:
	.long	0x3
3:
	.align 8
4:
