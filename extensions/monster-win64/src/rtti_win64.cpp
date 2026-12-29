/*
 * Windows x64 MSVC RTTI reader for the NPCs-in-CS:S CEntity framework.
 *
 * The upstream reader assumes 32-bit absolute pointers in the Complete Object
 * Locator. MSVC x64 stores image-relative RVAs and includes pSelf. This reader
 * resolves those RVAs against the exact module containing the vtable and
 * validates memory ranges before walking the hierarchy.
 *
 * The surrounding CEntity framework is GPL-3.0-or-later.
 */
#include "rtti.h"

#if !defined(_WIN64)
#error rtti_win64.cpp must only be compiled for Windows x64.
#endif

#include <windows.h>
#include <cstdint>
#include <cstdlib>
#include <cstring>
#include <new>
#include <typeinfo>

namespace
{
struct RttiPmd64
{
    int32_t memberDisplacement;
    int32_t vbtableDisplacement;
    int32_t vbaseDisplacement;
};

struct RttiCompleteObjectLocator64
{
    uint32_t signature;
    uint32_t objectOffset;
    uint32_t constructorDisplacementOffset;
    int32_t typeDescriptorRva;
    int32_t classDescriptorRva;
    int32_t selfRva;
};

struct RttiClassHierarchyDescriptor64
{
    uint32_t signature;
    uint32_t attributes;
    uint32_t baseClassCount;
    int32_t baseClassArrayRva;
};

struct RttiBaseClassDescriptor64
{
    int32_t typeDescriptorRva;
    uint32_t containedBaseCount;
    RttiPmd64 where;
    uint32_t attributes;
    int32_t classHierarchyDescriptorRva;
};

struct RttiImageContext
{
    uintptr_t imageBase;
    uint32_t imageSize;
};

static_assert(sizeof(RttiCompleteObjectLocator64) == 24, "Unexpected MSVC x64 COL layout.");
static_assert(sizeof(RttiClassHierarchyDescriptor64) == 16, "Unexpected MSVC x64 CHD layout.");
static_assert(sizeof(RttiBaseClassDescriptor64) == 28, "Unexpected MSVC x64 BCD layout.");

bool IsReadableRange(const void *address, size_t length)
{
    if (address == nullptr || length == 0)
        return false;

    const uintptr_t start = reinterpret_cast<uintptr_t>(address);
    if (length > UINTPTR_MAX - start)
        return false;

    MEMORY_BASIC_INFORMATION info = {};
    if (VirtualQuery(address, &info, sizeof(info)) != sizeof(info))
        return false;

    if (info.State != MEM_COMMIT || (info.Protect & PAGE_GUARD) != 0 ||
        (info.Protect & PAGE_NOACCESS) != 0)
        return false;

    const DWORD protection = info.Protect & 0xff;
    const bool readable =
        protection == PAGE_READONLY ||
        protection == PAGE_READWRITE ||
        protection == PAGE_WRITECOPY ||
        protection == PAGE_EXECUTE_READ ||
        protection == PAGE_EXECUTE_READWRITE ||
        protection == PAGE_EXECUTE_WRITECOPY;

    if (!readable)
        return false;

    const uintptr_t regionStart = reinterpret_cast<uintptr_t>(info.BaseAddress);
    if (info.RegionSize > UINTPTR_MAX - regionStart)
        return false;

    const uintptr_t regionEnd = regionStart + info.RegionSize;
    return start >= regionStart && start + length <= regionEnd;
}

bool InitializeImageContext(
    const RttiCompleteObjectLocator64 *locator,
    RttiImageContext *context)
{
    if (locator == nullptr || context == nullptr ||
        !IsReadableRange(locator, sizeof(*locator)))
        return false;

    if (locator->signature != 1 || locator->selfRva <= 0)
        return false;

    const uintptr_t locatorAddress = reinterpret_cast<uintptr_t>(locator);
    if (static_cast<uintptr_t>(locator->selfRva) > locatorAddress)
        return false;

    const uintptr_t imageBase =
        locatorAddress - static_cast<uintptr_t>(locator->selfRva);

    const auto *dos = reinterpret_cast<const IMAGE_DOS_HEADER *>(imageBase);
    if (!IsReadableRange(dos, sizeof(*dos)) || dos->e_magic != IMAGE_DOS_SIGNATURE ||
        dos->e_lfanew <= 0)
        return false;

    const auto *nt = reinterpret_cast<const IMAGE_NT_HEADERS64 *>(
        imageBase + static_cast<uintptr_t>(dos->e_lfanew));

    if (!IsReadableRange(nt, sizeof(*nt)) ||
        nt->Signature != IMAGE_NT_SIGNATURE ||
        nt->OptionalHeader.Magic != IMAGE_NT_OPTIONAL_HDR64_MAGIC ||
        nt->FileHeader.Machine != IMAGE_FILE_MACHINE_AMD64)
        return false;

    const uint32_t imageSize = nt->OptionalHeader.SizeOfImage;
    if (imageSize == 0 ||
        static_cast<uintptr_t>(locator->selfRva) >= imageSize ||
        locatorAddress < imageBase ||
        locatorAddress - imageBase >= imageSize)
        return false;

    context->imageBase = imageBase;
    context->imageSize = imageSize;
    return true;
}

template <typename T>
const T *ResolveRva(const RttiImageContext &context, int32_t rva, size_t count = 1)
{
    if (rva <= 0 || count == 0)
        return nullptr;

    const uint64_t byteCount = static_cast<uint64_t>(sizeof(T)) * count;
    if (byteCount > UINT32_MAX ||
        static_cast<uint64_t>(static_cast<uint32_t>(rva)) + byteCount > context.imageSize)
        return nullptr;

    const uintptr_t address =
        context.imageBase + static_cast<uintptr_t>(static_cast<uint32_t>(rva));

    const T *resolved = reinterpret_cast<const T *>(address);
    return IsReadableRange(resolved, static_cast<size_t>(byteCount)) ? resolved : nullptr;
}

const RttiCompleteObjectLocator64 *FindCompleteObjectLocator(const void *object)
{
    if (!IsReadableRange(object, sizeof(void *)))
        return nullptr;

    const auto *vtable = *reinterpret_cast<void *const *const *>(object);
    if (vtable == nullptr)
        return nullptr;

    const auto *locatorSlot =
        reinterpret_cast<const uintptr_t *>(vtable) - 1;

    if (!IsReadableRange(locatorSlot, sizeof(uintptr_t)))
        return nullptr;

    const auto *locator = reinterpret_cast<const RttiCompleteObjectLocator64 *>(
        *locatorSlot);

    RttiImageContext context = {};
    return InitializeImageContext(locator, &context) ? locator : nullptr;
}
} // namespace

class CBaseType final : public IBaseType
{
public:
    CBaseType(const RttiBaseClassDescriptor64 *descriptor,
              ptrdiff_t offset,
              const RttiImageContext &context)
        : m_Offset(offset),
          m_BaseTypes(0),
          m_Bases(nullptr),
          m_TypeInfo(nullptr),
          m_Context(context)
    {
        if (descriptor == nullptr)
            return;

        const auto *typeDescriptor =
            ResolveRva<unsigned char>(m_Context, descriptor->typeDescriptorRva);
        if (typeDescriptor == nullptr ||
            !IsReadableRange(typeDescriptor, sizeof(void *) * 2 + 2))
            return;

        m_TypeInfo = reinterpret_cast<const std::type_info *>(typeDescriptor);

        const auto *hierarchy = ResolveRva<RttiClassHierarchyDescriptor64>(
            m_Context, descriptor->classHierarchyDescriptorRva);
        if (hierarchy == nullptr ||
            hierarchy->baseClassCount == 0 ||
            hierarchy->baseClassCount > 512)
            return;

        const auto *baseClassArray = ResolveRva<int32_t>(
            m_Context, hierarchy->baseClassArrayRva, hierarchy->baseClassCount);
        if (baseClassArray == nullptr)
            return;

        // The hierarchy array is flattened. Each descriptor's contained-base
        // count lets us skip to the next direct base class.
        uint32_t index = 1;
        while (index < hierarchy->baseClassCount)
        {
            const auto *base = ResolveRva<RttiBaseClassDescriptor64>(
                m_Context, baseClassArray[index]);
            if (base == nullptr ||
                base->containedBaseCount >= hierarchy->baseClassCount - index)
            {
                m_BaseTypes = 0;
                return;
            }

            ++m_BaseTypes;
            index += base->containedBaseCount + 1;
        }

        if (m_BaseTypes == 0)
            return;

        m_Bases = static_cast<CBaseType *>(
            std::malloc(sizeof(CBaseType) * m_BaseTypes));
        if (m_Bases == nullptr)
        {
            m_BaseTypes = 0;
            return;
        }

        index = 1;
        size_t constructed = 0;
        while (index < hierarchy->baseClassCount && constructed < m_BaseTypes)
        {
            const auto *base = ResolveRva<RttiBaseClassDescriptor64>(
                m_Context, baseClassArray[index]);
            if (base == nullptr)
                break;

            new (&m_Bases[constructed]) CBaseType(
                base,
                m_Offset + static_cast<ptrdiff_t>(base->where.memberDisplacement),
                m_Context);
            if (!m_Bases[constructed].IsValid())
            {
                m_Bases[constructed].~CBaseType();
                break;
            }

            ++constructed;
            index += base->containedBaseCount + 1;
        }

        if (constructed != m_BaseTypes)
        {
            for (size_t i = 0; i < constructed; ++i)
                m_Bases[i].~CBaseType();
            std::free(m_Bases);
            m_Bases = nullptr;
            m_BaseTypes = 0;
        }
    }

    ~CBaseType() override
    {
        for (size_t i = 0; i < m_BaseTypes; ++i)
            m_Bases[i].~CBaseType();

        std::free(m_Bases);
    }

    bool IsValid() const
    {
        return m_TypeInfo != nullptr;
    }

    ptrdiff_t GetOffset() override
    {
        return m_Offset;
    }

    const std::type_info &GetTypeInfo() override
    {
        return *m_TypeInfo;
    }

    size_t GetNumBaseClasses() override
    {
        return m_BaseTypes;
    }

    IBaseType *GetBaseClass(size_t index) override
    {
        return index < m_BaseTypes ? &m_Bases[index] : nullptr;
    }

private:
    ptrdiff_t m_Offset;
    size_t m_BaseTypes;
    CBaseType *m_Bases;
    const std::type_info *m_TypeInfo;
    RttiImageContext m_Context;
};

class ClassTypeWrapper final : public IType
{
public:
    explicit ClassTypeWrapper(const void *object)
        : m_Type(nullptr)
    {
        const auto *locator = FindCompleteObjectLocator(object);
        if (locator == nullptr)
            return;

        RttiImageContext context = {};
        if (!InitializeImageContext(locator, &context))
            return;

        const auto *hierarchy = ResolveRva<RttiClassHierarchyDescriptor64>(
            context, locator->classDescriptorRva);
        if (hierarchy == nullptr || hierarchy->baseClassCount == 0 ||
            hierarchy->baseClassCount > 512)
            return;

        const auto *baseClassArray = ResolveRva<int32_t>(
            context, hierarchy->baseClassArrayRva, hierarchy->baseClassCount);
        if (baseClassArray == nullptr)
            return;

        const auto *rootDescriptor = ResolveRva<RttiBaseClassDescriptor64>(
            context, baseClassArray[0]);
        if (rootDescriptor == nullptr)
            return;

        m_Type = new (std::nothrow) CBaseType(rootDescriptor, 0, context);
        if (m_Type != nullptr && !m_Type->IsValid())
        {
            delete m_Type;
            m_Type = nullptr;
        }
    }

    ~ClassTypeWrapper() override
    {
        delete m_Type;
    }

    IBaseType *GetBaseType() override
    {
        return m_Type;
    }

    void Destroy() override
    {
        delete this;
    }

private:
    CBaseType *m_Type;
};

IType *GetType(const void *object)
{
    if (object == nullptr)
        return nullptr;

    auto *wrapper = new (std::nothrow) ClassTypeWrapper(object);
    if (wrapper == nullptr)
        return nullptr;

    if (wrapper->GetBaseType() == nullptr)
    {
        delete wrapper;
        return nullptr;
    }

    return wrapper;
}

const char *GetTypeName(const std::type_info &type)
{
    const char *name = type.name();
    if (name == nullptr)
        return "";

    if (std::strncmp(name, "class ", 6) == 0)
        return name + 6;

    if (std::strncmp(name, "struct ", 7) == 0)
        return name + 7;

    return name;
}
