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
	andq	$-32, %rsp
	subq	$96, %rsp
	movq	%fs:40, %rax
	movq	%rax, 88(%rsp)
	xorl	%eax, %eax
	vmovdqa	%ymm0, (%rsp)
	vmovdqa	%ymm0, 32(%rsp)
	testq	%rdx, %rdx
	je	.L2
	movq	%rdi, %rcx
	cmpq	$7, %rdx
	jbe	.L8
	movq	%rdx, %rdi
	vxorpd	%xmm3, %xmm3, %xmm3
	vmovapd	%ymm3, %ymm4
	shrq	$3, %rdi
	salq	$5, %rdi
	.p2align 4
	.p2align 3
.L4:
	vcvtps2pd	(%rsi,%rax), %ymm0
	vcvtps2pd	(%rcx,%rax), %ymm2
	vmovups	(%rcx,%rax), %ymm5
	vmovups	(%rsi,%rax), %ymm6
	addq	$32, %rax
	vextractf128	$0x1, %ymm6, %xmm1
	vcvtps2pd	%xmm1, %ymm1
	vsubpd	%ymm0, %ymm2, %ymm2
	vextractf128	$0x1, %ymm5, %xmm0
	vcvtps2pd	%xmm0, %ymm0
	vsubpd	%ymm1, %ymm0, %ymm0
	vfmadd231pd	%ymm2, %ymm2, %ymm3
	vfmadd231pd	%ymm0, %ymm0, %ymm4
	cmpq	%rdi, %rax
	jne	.L4
	movq	%rdx, %rax
	vmovapd	%ymm3, (%rsp)
	vmovapd	%ymm4, 32(%rsp)
	andq	$-8, %rax
	testb	$7, %dl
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
	addq	$6, %rax
	vmovsd	%xmm2, (%rsp)
	cmpq	%rdx, %rax
	jnb	.L2
	vcvtss2sd	(%rcx,%rax,4), %xmm0, %xmm1
	vcvtss2sd	(%rsi,%rax,4), %xmm0, %xmm0
	vsubsd	%xmm0, %xmm1, %xmm0
	vfmadd132sd	%xmm0, %xmm2, %xmm0
	vmovsd	%xmm0, (%rsp)
.L2:
	movq	88(%rsp), %rax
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
	andq	$-32, %rsp
	vpxor	%xmm0, %xmm0, %xmm0
	pushq	-8(%r10)
	pushq	%rbp
	movq	%rsp, %rbp
	.cfi_escape 0x10,0x6,0x2,0x76,0
	pushq	%r10
	.cfi_escape 0xf,0x3,0x76,0x78,0x6
	subq	$328, %rsp
	movq	%fs:40, %rax
	movq	%rax, -24(%rbp)
	xorl	%eax, %eax
	vmovdqa	%ymm0, -240(%rbp)
	vmovdqa	%ymm0, -208(%rbp)
	vmovdqa	%ymm0, -176(%rbp)
	vmovdqa	%ymm0, -144(%rbp)
	vmovdqa	%ymm0, -112(%rbp)
	vmovdqa	%ymm0, -80(%rbp)
	testq	%rdx, %rdx
	je	.L21
	movq	%rdi, %rcx
	cmpq	$7, %rdx
	jbe	.L37
	movq	%rdx, %rdi
	vxorpd	%xmm8, %xmm8, %xmm8
	vmovapd	%ymm8, %ymm7
	vmovapd	%ymm8, %ymm6
	shrq	$3, %rdi
	vmovapd	%ymm8, %ymm5
	vmovapd	%ymm8, %ymm4
	vmovapd	%ymm8, %ymm9
	salq	$5, %rdi
	.p2align 4
	.p2align 3
.L23:
	vmovups	(%rcx,%rax), %ymm2
	vmovups	(%rsi,%rax), %ymm0
	vcvtps2pd	(%rcx,%rax), %ymm3
	vextractf128	$0x1, %ymm2, %xmm1
	vcvtps2pd	(%rsi,%rax), %ymm2
	vcvtps2pd	%xmm1, %ymm1
	vextractf128	$0x1, %ymm0, %xmm0
	vcvtps2pd	%xmm0, %ymm0
	addq	$32, %rax
	vfmadd231pd	%ymm3, %ymm3, %ymm6
	vfmadd231pd	%ymm1, %ymm1, %ymm5
	vfmadd231pd	%ymm0, %ymm1, %ymm7
	vfmadd231pd	%ymm0, %ymm0, %ymm9
	vfmadd231pd	%ymm2, %ymm3, %ymm8
	vfmadd231pd	%ymm2, %ymm2, %ymm4
	cmpq	%rdi, %rax
	jne	.L23
	movq	%rdx, %rax
	vmovapd	%ymm8, -112(%rbp)
	vmovapd	%ymm7, -80(%rbp)
	andq	$-8, %rax
	vmovapd	%ymm6, -176(%rbp)
	vmovapd	%ymm5, -144(%rbp)
	vmovapd	%ymm4, -240(%rbp)
	vmovapd	%ymm9, -208(%rbp)
	testb	$7, %dl
	je	.L21
.L22:
	leaq	1(%rax), %rdi
	vxorps	%xmm0, %xmm0, %xmm0
	vcvtss2sd	(%rcx,%rax,4), %xmm0, %xmm3
	vcvtss2sd	(%rsi,%rax,4), %xmm0, %xmm2
	vmovsd	%xmm3, %xmm3, %xmm1
	vfmadd213sd	-176(%rbp), %xmm3, %xmm3
	vfmadd213sd	-112(%rbp), %xmm2, %xmm1
	vmovsd	%xmm3, -176(%rbp)
	vfmadd213sd	-240(%rbp), %xmm2, %xmm2
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm2, -240(%rbp)
	cmpq	%rdx, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm5
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm1
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	2(%rax), %rdi
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm5, -176(%rbp)
	vmovsd	%xmm4, -240(%rbp)
	cmpq	%rdx, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm3
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm1
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	3(%rax), %rdi
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm3, -176(%rbp)
	vmovsd	%xmm2, -240(%rbp)
	cmpq	%rdx, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm5
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm1
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	leaq	4(%rax), %rdi
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm5, -176(%rbp)
	vmovsd	%xmm4, -240(%rbp)
	cmpq	%rdx, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm3
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm2
	vfmadd231sd	%xmm2, %xmm3, %xmm1
	vfmadd132sd	%xmm3, %xmm5, %xmm3
	leaq	5(%rax), %rdi
	vfmadd132sd	%xmm2, %xmm4, %xmm2
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm3, -176(%rbp)
	vmovsd	%xmm2, -240(%rbp)
	cmpq	%rdx, %rdi
	jnb	.L21
	vcvtss2sd	(%rcx,%rdi,4), %xmm0, %xmm5
	vcvtss2sd	(%rsi,%rdi,4), %xmm0, %xmm4
	vfmadd231sd	%xmm4, %xmm5, %xmm1
	vfmadd132sd	%xmm5, %xmm3, %xmm5
	addq	$6, %rax
	vfmadd132sd	%xmm4, %xmm2, %xmm4
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm5, -176(%rbp)
	vmovsd	%xmm4, -240(%rbp)
	cmpq	%rdx, %rax
	jnb	.L21
	vcvtss2sd	(%rcx,%rax,4), %xmm0, %xmm2
	vcvtss2sd	(%rsi,%rax,4), %xmm0, %xmm0
	vfmadd231sd	%xmm2, %xmm0, %xmm1
	vfmadd132sd	%xmm2, %xmm5, %xmm2
	vfmadd132sd	%xmm0, %xmm4, %xmm0
	vmovsd	%xmm1, -112(%rbp)
	vmovsd	%xmm2, -176(%rbp)
	vmovsd	%xmm0, -240(%rbp)
.L21:
	vxorpd	%xmm2, %xmm2, %xmm2
	movl	$0, %ecx
	vaddsd	-176(%rbp), %xmm2, %xmm0
	vaddsd	-168(%rbp), %xmm0, %xmm0
	vaddsd	-160(%rbp), %xmm0, %xmm0
	vaddsd	-152(%rbp), %xmm0, %xmm0
	vaddsd	-144(%rbp), %xmm0, %xmm0
	vaddsd	-136(%rbp), %xmm0, %xmm0
	vaddsd	-128(%rbp), %xmm0, %xmm0
	vaddsd	-120(%rbp), %xmm0, %xmm0
	vucomisd	%xmm2, %xmm0
	setnp	%dl
	cmovne	%ecx, %edx
	vaddsd	-240(%rbp), %xmm2, %xmm1
	vaddsd	-232(%rbp), %xmm1, %xmm1
	vaddsd	-224(%rbp), %xmm1, %xmm1
	vaddsd	-216(%rbp), %xmm1, %xmm1
	vaddsd	-208(%rbp), %xmm1, %xmm1
	vaddsd	-200(%rbp), %xmm1, %xmm1
	vaddsd	-192(%rbp), %xmm1, %xmm1
	vaddsd	-184(%rbp), %xmm1, %xmm1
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
	movq	-24(%rbp), %rax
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
	vmovsd	-112(%rbp), %xmm3
	vmovsd	-104(%rbp), %xmm10
	vmovsd	-96(%rbp), %xmm9
	vmovsd	-88(%rbp), %xmm8
	vmovsd	-80(%rbp), %xmm7
	vmovsd	-72(%rbp), %xmm6
	vmovsd	-64(%rbp), %xmm5
	vmovsd	-56(%rbp), %xmm4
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
	vmovsd	%xmm5, -312(%rbp)
	vmovsd	%xmm6, -304(%rbp)
	vmovsd	%xmm7, -296(%rbp)
	vmovsd	%xmm8, -288(%rbp)
	vmovsd	%xmm9, -280(%rbp)
	vmovsd	%xmm10, -272(%rbp)
	vmovsd	%xmm3, -264(%rbp)
	vmovsd	%xmm4, -256(%rbp)
	vmovsd	%xmm1, -248(%rbp)
	vzeroupper
	call	sqrt@PLT
	vmovsd	-312(%rbp), %xmm5
	vmovsd	%xmm0, %xmm0, %xmm2
	vmovsd	-304(%rbp), %xmm6
	vmovsd	-296(%rbp), %xmm7
	vmovsd	-288(%rbp), %xmm8
	vmovsd	-280(%rbp), %xmm9
	vmovsd	-272(%rbp), %xmm10
	vmovsd	-264(%rbp), %xmm3
	vmovsd	-256(%rbp), %xmm4
	vmovsd	-248(%rbp), %xmm1
	jmp	.L31
.L54:
	vmovsd	%xmm5, -312(%rbp)
	vmovsd	%xmm6, -304(%rbp)
	vmovsd	%xmm7, -296(%rbp)
	vmovsd	%xmm8, -288(%rbp)
	vmovsd	%xmm9, -280(%rbp)
	vmovsd	%xmm10, -272(%rbp)
	vmovsd	%xmm3, -264(%rbp)
	vmovsd	%xmm4, -256(%rbp)
	vmovsd	%xmm2, -248(%rbp)
	vmovsd	%xmm1, %xmm1, %xmm0
	call	sqrt@PLT
	vmovsd	-312(%rbp), %xmm5
	vmovsd	%xmm0, %xmm0, %xmm1
	vmovsd	-304(%rbp), %xmm6
	vmovsd	-296(%rbp), %xmm7
	vmovsd	-288(%rbp), %xmm8
	vmovsd	-280(%rbp), %xmm9
	vmovsd	-272(%rbp), %xmm10
	vmovsd	-264(%rbp), %xmm3
	vmovsd	-256(%rbp), %xmm4
	vmovsd	-248(%rbp), %xmm2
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
