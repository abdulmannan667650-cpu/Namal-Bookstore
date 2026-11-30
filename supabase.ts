// TypeScript Database Definitions for NAMAL BOOK STORE (Supabase PostgreSQL)

export type Json =
  | string
  | number
  | boolean
  | null
  | { [key: string]: Json | undefined }
  | Json[]

export interface Database {
  public: {
    Tables: {
      profiles: {
        Row: {
          id: string
          email: string | null
          full_name: string | null
          phone: string | null
          default_address: string | null
          default_city: string | null
          default_province: string
          avatar_url: string | null
          created_at: string
          updated_at: string
        }
        Insert: {
          id: string
          email?: string | null
          full_name?: string | null
          phone?: string | null
          default_address?: string | null
          default_city?: string | null
          default_province?: string
          avatar_url?: string | null
          created_at?: string
          updated_at?: string
        }
        Update: {
          email?: string | null
          full_name?: string | null
          phone?: string | null
          default_address?: string | null
          default_city?: string | null
          default_province?: string
          avatar_url?: string | null
          updated_at?: string
        }
      }
      categories: {
        Row: {
          id: string
          name: string
          slug: string
          description: string | null
          icon: string | null
          display_order: number
          is_active: boolean
          created_at: string
          updated_at: string
        }
        Insert: {
          id?: string
          name: string
          slug: string
          description?: string | null
          icon?: string | null
          display_order?: number
          is_active?: boolean
          created_at?: string
          updated_at?: string
        }
        Update: {
          name?: string
          slug?: string
          description?: string | null
          icon?: string | null
          display_order?: number
          is_active?: boolean
          updated_at?: string
        }
      }
      products: {
        Row: {
          id: string
          title: string
          slug: string
          author: string
          description: string | null
          short_description: string | null
          category_id: string | null
          original_price: number | null
          sale_price: number
          stock_quantity: number
          sku: string | null
          featured: boolean
          bestseller: boolean
          new_arrival: boolean
          published_status: 'published' | 'draft' | 'archived'
          isbn: string | null
          pages: number | null
          language: string | null
          book_format: string | null
          publisher: string | null
          created_date: string
          updated_date: string
        }
        Insert: {
          id?: string
          title: string
          slug: string
          author: string
          description?: string | null
          short_description?: string | null
          category_id?: string | null
          original_price?: number | null
          sale_price: number
          stock_quantity?: number
          sku?: string | null
          featured?: boolean
          bestseller?: boolean
          new_arrival?: boolean
          published_status?: 'published' | 'draft' | 'archived'
          isbn?: string | null
          pages?: number | null
          language?: string | null
          book_format?: string | null
          publisher?: string | null
          created_date?: string
          updated_date?: string
        }
        Update: {
          title?: string
          slug?: string
          author?: string
          description?: string | null
          short_description?: string | null
          category_id?: string | null
          original_price?: number | null
          sale_price?: number
          stock_quantity?: number
          sku?: string | null
          featured?: boolean
          bestseller?: boolean
          new_arrival?: boolean
          published_status?: 'published' | 'draft' | 'archived'
          isbn?: string | null
          pages?: number | null
          language?: string | null
          book_format?: string | null
          publisher?: string | null
          updated_date?: string
        }
      }
      product_images: {
        Row: {
          id: string
          product_id: string
          image_url: string
          alt_text: string | null
          display_order: number
          is_primary: boolean
          created_at: string
        }
      }
      orders: {
        Row: {
          id: string
          order_number: string
          customer_id: string | null
          customer_name: string
          phone: string
          email: string | null
          full_address: string
          city: string
          province: string
          payment_method: 'cod' | 'jazzcash' | 'easypaisa' | 'bank_transfer' | 'card'
          payment_status: 'pending' | 'paid' | 'failed' | 'refunded'
          order_status: 'pending' | 'processing' | 'shipped' | 'delivered' | 'cancelled'
          subtotal: number
          discount: number
          shipping_charges: number
          total: number
          tracking_information: Json
          notes: string | null
          created_date: string
          updated_date: string
        }
      }
      order_items: {
        Row: {
          id: string
          order_id: string
          product_id: string | null
          book_title_snapshot: string
          price_snapshot: number
          quantity: number
          subtotal: number
          created_at: string
        }
      }
      coupons: {
        Row: {
          id: string
          code: string
          discount_type: 'percentage' | 'fixed'
          discount_value: number
          min_order_amount: number
          max_discount_amount: number | null
          usage_limit: number | null
          times_used: number
          valid_from: string
          valid_until: string | null
          is_active: boolean
          created_at: string
        }
      }
      reviews: {
        Row: {
          id: string
          product_id: string
          user_id: string | null
          reviewer_name: string
          reviewer_city: string | null
          rating: number
          comment: string
          is_verified_purchase: boolean
          status: 'pending' | 'approved' | 'rejected'
          created_at: string
        }
      }
      banners: {
        Row: {
          id: string
          title: string
          subtitle: string | null
          link_url: string | null
          image_url: string
          position: 'home_hero' | 'promo_strip' | 'seasonal_featured' | 'sidebar'
          display_order: number
          is_active: boolean
          start_date: string
          end_date: string | null
          created_at: string
        }
      }
      bundles: {
        Row: {
          id: string
          title: string
          slug: string
          description: string | null
          bundle_price: number
          original_total_price: number | null
          is_active: boolean
          created_at: string
        }
      }
      bundle_items: {
        Row: {
          id: string
          bundle_id: string
          product_id: string
          quantity: number
        }
      }
      shipping_rules: {
        Row: {
          id: string
          name: string
          city_or_region: string
          standard_fee: number
          free_shipping_threshold: number
          estimated_days: string
          is_active: boolean
          created_at: string
        }
      }
      site_settings: {
        Row: {
          key: string
          value: Json
          description: string | null
          updated_at: string
        }
      }
      admin_roles: {
        Row: {
          id: string
          user_id: string
          role: 'super_admin' | 'store_manager' | 'fulfillment'
          granted_by: string | null
          created_at: string
        }
      }
    }
  }
}
